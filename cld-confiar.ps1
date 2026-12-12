# cld-confiar.ps1 - chamado pelo cld.cmd: abre o Windows Terminal com o Claude e,
# se aparecer a pergunta "Yes, I trust this folder", escolhe "Yes" e aperta Enter.
# https://github.com/Guilhermecmt/cld
#
# Nao usa a janela da frente: liga-se ao console do Claude que acabou de abrir,
# le o texto da tela dele e so escreve as teclas ali dentro quando a pergunta
# esta visivel. Assim nada vai parar em outra janela, e se a pasta ja e
# confiavel (a pergunta nao aparece) nenhuma tecla e enviada.
param(
  [Parameter(Mandatory = $true)][string]$Pasta,
  [Parameter(Mandatory = $true)][string]$Claude
)

$ErrorActionPreference = 'Stop'
$log = Join-Path $env:TEMP 'cld-confiar.log'
function Write-Log([string]$m) { Add-Content -Path $log -Value ((Get-Date -Format 'dd/MM HH:mm:ss') + ' ' + $m) }
trap { Write-Log ("ERRO: " + $_); exit 1 }

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;

public static class CldConsole {
  [DllImport("kernel32.dll", SetLastError = true)] static extern bool FreeConsole();
  [DllImport("kernel32.dll", SetLastError = true)] static extern bool AttachConsole(uint pid);
  [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
  static extern IntPtr CreateFileW(string name, uint access, uint share, IntPtr sec, uint disp, uint flags, IntPtr tmpl);
  [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);

  [StructLayout(LayoutKind.Sequential)] struct COORD { public short X, Y; }
  [StructLayout(LayoutKind.Sequential)] struct SMALL_RECT { public short Left, Top, Right, Bottom; }
  [StructLayout(LayoutKind.Sequential)] struct CSBI {
    public COORD Size; public COORD Cursor; public ushort Attr; public SMALL_RECT Window; public COORD Max;
  }
  [DllImport("kernel32.dll", SetLastError = true)] static extern bool GetConsoleScreenBufferInfo(IntPtr h, out CSBI i);
  [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
  static extern bool ReadConsoleOutputCharacterW(IntPtr h, StringBuilder buf, uint len, COORD at, out uint read);

  [StructLayout(LayoutKind.Explicit, CharSet = CharSet.Unicode)] struct KEY_EVENT {
    [FieldOffset(0)] public int KeyDown; [FieldOffset(4)] public ushort Repeat;
    [FieldOffset(6)] public ushort VKey; [FieldOffset(8)] public ushort Scan;
    [FieldOffset(10)] public char Char; [FieldOffset(12)] public uint Ctrl;
  }
  [StructLayout(LayoutKind.Explicit)] struct INPUT_RECORD {
    [FieldOffset(0)] public ushort Type; [FieldOffset(4)] public KEY_EVENT Key;
  }
  [DllImport("kernel32.dll", SetLastError = true)]
  static extern bool WriteConsoleInputW(IntPtr h, INPUT_RECORD[] recs, uint n, out uint written);

  const uint RW = 0xC0000000, SHARE = 3, OPEN = 3;
  static IntPtr Abrir(string n) { return CreateFileW(n, RW, SHARE, IntPtr.Zero, OPEN, 0, IntPtr.Zero); }

  public static bool Ligar(uint pid) { FreeConsole(); return AttachConsole(pid); }
  public static void Soltar() { FreeConsole(); }

  // Texto da parte visivel da tela do console ligado.
  public static string Tela() {
    IntPtr h = Abrir("CONOUT$");
    if (h == new IntPtr(-1)) return "";
    try {
      CSBI i; if (!GetConsoleScreenBufferInfo(h, out i)) return "";
      int w = i.Size.X, top = i.Window.Top, rows = i.Window.Bottom - i.Window.Top + 1;
      var sb = new StringBuilder(w * rows + 1); uint lidos;
      COORD at; at.X = 0; at.Y = (short)top;
      ReadConsoleOutputCharacterW(h, sb, (uint)(w * rows), at, out lidos);
      return sb.ToString();
    } finally { CloseHandle(h); }
  }

  static INPUT_RECORD Tecla(ushort vk, ushort scan, char c, bool down) {
    var r = new INPUT_RECORD(); r.Type = 1;
    r.Key.KeyDown = down ? 1 : 0; r.Key.Repeat = 1; r.Key.VKey = vk; r.Key.Scan = scan; r.Key.Char = c;
    r.Key.Ctrl = vk == 0x28 ? 0x100u : 0u; // seta = tecla estendida
    return r;
  }

  public static bool Apertar(string qual) {
    IntPtr h = Abrir("CONIN$");
    if (h == new IntPtr(-1)) return false;
    try {
      INPUT_RECORD[] recs = qual == "baixo"
        ? new[] { Tecla(0x28, 0x50, '\0', true), Tecla(0x28, 0x50, '\0', false) }
        : new[] { Tecla(0x0D, 0x1C, '\r', true), Tecla(0x0D, 0x1C, '\r', false) };
      uint w; return WriteConsoleInputW(h, recs, (uint)recs.Length, out w) && w == recs.Length;
    } finally { CloseHandle(h); }
  }
}
'@

# claude.exe (instalador nativo) ou node.exe (instalacao pelo npm).
$nomes = @('claude', 'node')
$antes = @(Get-Process $nomes -ErrorAction SilentlyContinue | ForEach-Object { $_.Id })

# -w new: sempre janela nova, para nao cair como aba numa janela ja aberta.
$argumentos = @('-w', 'new', '-d', ('"' + $Pasta + '"'))
if ($Claude -match '\.(cmd|bat)$') { $argumentos += @("`"$env:ComSpec`"", '/d', '/c', 'call', ('"' + $Claude + '"')) }
else { $argumentos += ('"' + $Claude + '"') }
Start-Process wt.exe -ArgumentList $argumentos

# 1) Acha o processo do Claude novo (ate 20 s).
$novo = $null
$limite = (Get-Date).AddSeconds(20)
while (-not $novo -and (Get-Date) -lt $limite) {
  Start-Sleep -Milliseconds 250
  $novo = Get-Process $nomes -ErrorAction SilentlyContinue |
    Where-Object { $antes -notcontains $_.Id } | Sort-Object StartTime -Descending | Select-Object -First 1
}
if (-not $novo) { Write-Log "nao achei o Claude novo ($Pasta)"; exit 0 }

# 2) Liga-se ao console dele e espera a pergunta aparecer (ate 30 s).
$viu = $false
$limite = (Get-Date).AddSeconds(30)
while ((Get-Date) -lt $limite -and -not $novo.HasExited) {
  Start-Sleep -Milliseconds 300
  if (-not [CldConsole]::Ligar([uint32]$novo.Id)) { continue }
  $tela = [CldConsole]::Tela()
  if ($tela -match 'Yes, I trust this folder') { $viu = $true; break }
  # Chat ja aberto: a pasta e confiavel, nao ha o que apertar.
  if ($tela -match 'shift\+tab to cycle|for shortcuts|\? for help') { break }
  [CldConsole]::Soltar()
}
if (-not $viu) { [CldConsole]::Soltar(); Write-Log "sem pergunta de confianca ($Pasta)"; exit 0 }

# 3) Leva a selecao ate "Yes" e aperta Enter, so no console do Claude novo.
# A seta de selecao e o caractere U+276F; "Yes" ja foi a primeira opcao em versoes antigas.
$seta = [string][char]0x276F
$noYes = $seta + '\s*(\d\.\s*)?Yes, I trust this folder'
Start-Sleep -Milliseconds 300
$descidas = 0
while ([CldConsole]::Tela() -notmatch $noYes -and $descidas -lt 3) {
  [void][CldConsole]::Apertar('baixo')
  $descidas++
  Start-Sleep -Milliseconds 250
}
if ([CldConsole]::Tela() -notmatch $noYes) { [CldConsole]::Soltar(); Write-Log "nao consegui marcar Yes ($Pasta)"; exit 0 }
$ok = [CldConsole]::Apertar('enter')
[CldConsole]::Soltar()
Write-Log "confianca aceita em $Pasta (descidas=$descidas enter=$ok)"
