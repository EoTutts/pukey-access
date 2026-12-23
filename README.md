# Pukey Access

Mod de acessibilidade para **PUKEY GODDESS SHOT TRICK** (*Drunken Goddess Reflux*) no Windows. Com NVDA e teclado, o mod dá acesso aos menus, à mão, às cartas, aos avisos do duelo e aos objetos interativos da exploração 3D.

## Instalar

1. Feche o jogo e baixe **PukeyAccess-Instalador.zip** na [página da versão mais recente](https://github.com/EoTutts/pukey-access/releases/latest).
2. Extraia todo o conteúdo e abra **Instalar ou atualizar pelo GitHub.cmd**. O instalador baixa e verifica a versão mais recente e procura a pasta do jogo na Steam.
3. Com o NVDA ativo, abra o jogo pela Steam. A ponte de fala inicia automaticamente. Pressione **F1** para ouvir a ajuda da tela atual.

Para instalar sem downloads durante a instalação, use **PukeyAccess-Windows-x64.zip** com **Instalar Pukey Access.cmd**. A instalação foi preparada para Windows x64 e testada com a versão 1.0.2 do jogo, build Steam 27430232, e o NVDA 2026.3.

## Atualizar

Em **Configurações**, pressione **Tab** até **Pukey Access**. Vá até **Buscar atualizações** e confirme com **Enter**. Se houver uma versão nova, o mod baixa e verifica o pacote, fecha o jogo normalmente, substitui a versão antiga e reabre pela Steam. Faça a busca depois de salvar seu progresso. As preferências e os demais mods são preservados.

O [manual do jogador](release/README.md) tem os atalhos, os modos de verbosidade, a caminhada automática, as instruções de remoção e a solução de problemas.

## Preparar uma release

No Windows x64, execute `Pack.ps1` no PowerShell. O script chama `Build.ps1`, que verifica os arquivos do UE4SS e do NVDA Controller Client, compila a ponte e monta os dois ZIPs em `.local/release`. O jogo e o NVDA são obtidos separadamente.

Atualize `Version.txt` e publique uma release estável com a tag `v` seguida da versão, por exemplo `v1.0.0`. Anexe `PukeyAccess-Instalador.zip` e `PukeyAccess-Windows-x64.zip`. O atualizador consulta a release estável mais recente e usa o SHA-256 informado pelo GitHub para verificar o ZIP completo. [Documentação da API de releases do GitHub](https://docs.github.com/en/rest/releases/releases#get-the-latest-release)

O pacote completo inclui os avisos de licença e a documentação das dependências. O código-fonte do NVDA Controller Client está no projeto NVDA. [Código-fonte do NVDA](https://github.com/nvaccess/nvda)
