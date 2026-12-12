<p align="center"><img src="assets/cld.png" width="128" alt="Ícone do cld"></p>

<h1 align="center">cld</h1>

<p align="center"><b>Abra o Claude Code no Windows com um comando e caia direto no chat.</b></p>

Digite `cld` em qualquer pasta e uma janela nova do Windows Terminal abre com o [Claude Code](https://claude.com/claude-code) já rodando ali. Se o Claude perguntar se você confia na pasta, o `cld` responde por você.

```
PS C:\dev\meu-projeto> cld
```

Sem `cld`, toda vez que você abre o Claude numa pasta nova (e **sempre** na sua pasta de usuário) aparece isto:

```
Quick safety check: Is this a project you created or one you trust?

❯ No, exit
  Yes, I trust this folder

enter to confirm · esc to cancel
```

Com `cld`, a pergunta pisca e some, e você já está no chat.

*[English below](#english)*

---

## Instalar

Abra o **PowerShell** e cole:

```powershell
irm https://raw.githubusercontent.com/Guilhermecmt/cld/main/install.ps1 | iex
```

Quer também um atalho **"Claude Code"** na Área de Trabalho? Use este no lugar:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Guilhermecmt/cld/main/install.ps1))) -Atalho
```

O instalador:

1. copia `cld.cmd`, `cld-confiar.ps1` e o ícone para `%USERPROFILE%\.local\bin` (a mesma pasta do instalador oficial do Claude Code);
2. coloca essa pasta no seu PATH, se ainda não estiver;
3. cria o atalho **cld** no Menu Iniciar, para ele aparecer com ícone na busca do Windows;
4. com `-Atalho`, cria também o atalho na Área de Trabalho.

Depois, abra um terminal novo.

<details>
<summary>Prefere instalar à mão?</summary>

Baixe [`cld.cmd`](cld.cmd) e [`cld-confiar.ps1`](cld-confiar.ps1) e coloque os dois **na mesma pasta**, de preferência uma que esteja no PATH. Para ter o ícone na busca, crie um atalho para o `cld.cmd` em `%APPDATA%\Microsoft\Windows\Start Menu\Programs` usando [`assets/cld.ico`](assets/cld.ico).

</details>

## Usar

| Comando | O que faz |
| --- | --- |
| `cld` | Abre o Claude na pasta onde você está |
| `cld C:\dev\projeto` | Abre o Claude na pasta indicada |

Também funciona pela **busca do Windows** (aperte `Win`, digite `cld`), pelo **Executar** (`Win + R` → `cld`) e pelo atalho da Área de Trabalho.

## Precisa de

- Windows 10 ou 11 com o [Windows Terminal](https://aka.ms/terminal) (o Windows 11 já vem com ele)
- [Claude Code](https://claude.com/claude-code), pelo instalador nativo ou pelo npm

## Antes de usar: o que você está aceitando

A pergunta de confiança existe por um motivo: dentro de uma pasta confiável, o Claude Code pode ler, editar e rodar arquivos. **Ao abrir uma pasta com `cld`, você está dizendo "sim, confio" sem ler a pergunta.** Use o `cld` nas suas próprias pastas e projetos. Para um repositório desconhecido que acabou de baixar, abra com `claude` normal e decida você mesmo.

## Como funciona

O `cld.cmd` acha o Claude e entrega o trabalho ao `cld-confiar.ps1`, que:

1. abre uma janela **nova** do Windows Terminal com o Claude na pasta;
2. se conecta ao console desse Claude, e só dele, e lê o que está na tela;
3. quando aparece **"Yes, I trust this folder"**, move a seleção até essa opção, confere que ela ficou marcada e aperta Enter.

Alguns cuidados que vêm daí:

- **As teclas nunca vão para outra janela.** Elas são escritas direto no console do Claude que acabou de abrir, então não importa se você clicou no navegador enquanto ele carregava.
- **Se a pasta já é confiável, nada é apertado.** Sem a pergunta na tela, o script não faz nada. Isso importa porque, no chat, Seta para baixo + Enter reenviaria uma mensagem antiga.
- **Se algo não bater, ele desiste.** Se a pergunta não aparecer em 30 segundos ou a opção "Yes" não ficar marcada, o script sai e deixa a pergunta para você.

## Problemas?

Cada abertura grava uma linha em `%TEMP%\cld-confiar.log`, dizendo se aceitou, se não viu a pergunta ou se deu erro:

```powershell
Get-Content $env:TEMP\cld-confiar.log -Tail 5
```

- **"Nao achei o Claude Code"**: o Claude não está em `%USERPROFILE%\.local\bin` nem no PATH. Rode `claude --version` para conferir.
- **A pergunta continua aparecendo**: veja o log. Se a frase da pergunta mudar numa versão nova do Claude Code, abra uma [issue](https://github.com/Guilhermecmt/cld/issues).

## Desinstalar

```powershell
Remove-Item "$env:USERPROFILE\.local\bin\cld.cmd", "$env:USERPROFILE\.local\bin\cld-confiar.ps1", "$env:USERPROFILE\.local\bin\cld.ico"
Remove-Item "$([Environment]::GetFolderPath('Programs'))\cld.lnk"
```

Se criou o atalho "Claude Code" na Área de Trabalho, apague-o também.

## Licença

[MIT](LICENSE). Este projeto não é oficial nem tem ligação com a Anthropic.

---

## English

**`cld` opens Claude Code in a new Windows Terminal window and answers the "Do you trust this folder?" prompt for you**, so you land straight in the chat.

**Install** (PowerShell):

```powershell
irm https://raw.githubusercontent.com/Guilhermecmt/cld/main/install.ps1 | iex
```

Add a desktop shortcut with `& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Guilhermecmt/cld/main/install.ps1))) -Atalho`.

**Use**: `cld` opens Claude in the current folder; `cld C:\path` opens it there. The installer also adds a `cld` Start Menu shortcut, so it shows up with its icon in Windows search.

**How it works**: the helper attaches to the new Claude process's own console, reads its screen, and only when "Yes, I trust this folder" is visible does it select that option, check that it is selected, and press Enter. Keys never go to whatever window is in focus, and nothing is pressed when the folder is already trusted.

**Heads-up**: opening a folder with `cld` means trusting it without reading the prompt. Inside a trusted folder, Claude Code can read, edit and run files. Use it for your own projects, not for code you just downloaded.

Requires Windows 10/11, Windows Terminal and Claude Code (native installer or npm). Log at `%TEMP%\cld-confiar.log`. MIT licensed. Not affiliated with Anthropic.
