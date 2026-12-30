# Pukey Access

[English README](README.md)

Mod de acessibilidade para **PUKEY GODDESS SHOT TRICK**, também chamado **Drunken Goddess Reflux**. O mod permite usar o NVDA e o teclado para navegar pelos menus, acompanhar os duelos, escolher cartas e alvos e localizar objetos interativos na exploração 3D.

## Requisitos

- Windows de 64 bits e o jogo instalado pela Steam. O mod foi validado na versão 1.0.2 do jogo, build Steam `27430232`. Atualizações do jogo podem afetar a compatibilidade.
- NVDA instalado ou em execução como cópia portátil. A integração foi testada com o NVDA 2026.3.
- Internet para baixar a versão mais recente e permissão para gravar na pasta do jogo. O instalador baixa o carregador UE4SS e a ponte do NVDA junto com o mod.

## Instalação e atualização

1. Feche o jogo e baixe [PukeyAccess-Installer.exe](https://github.com/EoTutts/pukey-access/releases/latest/download/PukeyAccess-Installer.exe).
2. Abra o executável. Use as setas para escolher **Português (Brasil)** ou **English** e pressione **Enter** ou selecione **Avançar**. O instalador começa em português do Brasil quando o idioma de exibição do Windows é português. Para os demais idiomas, começa em inglês.
3. Selecione **Baixar e instalar** ou pressione **Enter** para iniciar. Selecione **Voltar** para trocar o idioma. O instalador localiza o jogo na Steam, baixa a versão estável mais recente e verifica o arquivo antes da instalação. O NVDA pode anunciar a porcentagem da barra de progresso da instalação, conforme suas configurações de barras de progresso.
4. Aguarde a confirmação de instalação e feche o instalador.
5. Com o NVDA ativo, abra o jogo pelo botão **Jogar** da Steam. A ponte do NVDA inicia junto com o jogo. No menu inicial, pressione **F1** para ouvir a ajuda.

Com o jogo fechado, você pode atualizar pelo mesmo executável. Escolha o idioma e selecione **Avançar** e **Baixar e instalar**. Se já tiver a versão mais recente, o instalador informa que o mod está atualizado.

### Atualizar dentro do jogo

Abra **Configurações**, pressione **Tab** até **Pukey Access** e selecione **Buscar atualizações**. Pressione **Enter** ou clique nessa opção. O NVDA anuncia o início da busca. Se uma versão mais recente estiver disponível, o atualizador baixa e valida o pacote, solicita o encerramento normal do jogo, substitui a pasta do mod e reabre o jogo pela Steam. A ação reinicia a sessão, então use-a após salvar o progresso.

Se o mod já estiver atualizado, uma janela informa a versão instalada e o jogo continua aberto. As preferências ficam em `%LOCALAPPDATA%\PukeyAccess.ini` e são preservadas. Os arquivos da versão anterior do Pukey Access são removidos após a substituição.

## Menus e configurações

As setas percorrem os itens em sequência, inclusive quando a tela tem mais de uma coluna. Use **Enter** para confirmar e **Esc** para voltar. Em **Configurações**, **Tab** avança entre **Geral**, **Som**, **Idioma** e **Pukey Access**, e **Shift+Tab** retorna à aba anterior. Em um controle deslizante, **Esquerda** e **Direita** mudam o valor mantendo o foco no controle. **Cima** e **Baixo** passam para outra opção.

Na vinheta de abertura, **Pular** recebe foco assim que fica disponível. Durante os eventos da história, use **Esc** para selecionar **Pular** e **Enter** para acionar. As setas ignoram essa opção nesses eventos.

Na aba **Pukey Access**, use **Cima** e **Baixo** para escolher uma opção e **Esquerda**, **Direita** ou **Enter** para alterá-la. O mod salva as alterações imediatamente.

| Opção | Comportamento |
| --- | --- |
| Idioma | Pode seguir o idioma do jogo ou usar português do Brasil, inglês, espanhol, francês ou turco nos anúncios do mod. |
| Legendas | Em **Sim**, mostra as legendas de diálogo e lê as falas no NVDA. Em **Não**, oculta as legendas e silencia a leitura das falas pelo NVDA. Menus, dicas e avisos continuam sendo lidos. |
| Verbosidade | **Curto** é o padrão. Lê o essencial, como o nome e o valor de um item de menu ou a direção de um alvo. **Detalhado** acrescenta contexto, como a posição do item e a distância do alvo. Ambos os modos leem as informações completas das cartas. |
| Buscar atualizações | Consulta a última versão estável no GitHub. Pressione **Enter** para buscar. |

## Duelo

| Tecla | Ação |
| --- | --- |
| **F1** | Lê a ajuda da etapa atual, incluindo dicas visíveis e os detalhes da carta em foco. |
| **F2** | Repete o anúncio da ação pendente ou do item em foco. |
| **T** | Lê o turno e o placar completo de embriaguez do jogador e de Femme em qualquer verbosidade. |
| **M** | Abre **Ver status** ou **Ver mão**, conforme a fase. Pressione novamente para fechar o painel. |
| **B** | Lê as bebidas mostradas na roleta do turno, com quantidade e teor. Pode ser usado depois da mistura. |
| **C** | Lê o saldo de moedas. |

- Ao focar **Trocar bebidas**, o NVDA anuncia o preço ou informa que a troca é grátis.
- Quando for hora de escolher um copo, use **Esquerda** e **Direita** para ouvir a posição e o teor. O teor de um copo permanece oculto até o jogo revelá-lo. Pressione **Enter** para escolher.
- Ao navegar pela mão, o NVDA anuncia o nome da carta, seu efeito, a embriaguez exigida e se ela pode ser usada, nos dois modos. O motivo de um bloqueio é lido quando o jogo o fornece. **F1** repete a descrição com a ajuda da etapa.
- Se a carta exigir um alvo, o mod pede que você escolha. Use **Esquerda** e **Direita** para ouvir os alvos válidos em sequência e **Enter** para aplicar a carta.
- Depois de cada dose, **Curto** anuncia apenas a alteração de embriaguez e de quem foi, por exemplo, “Embriaguez de Femme, mais 1”. **Detalhado** anuncia o placar completo.
- O NVDA lê dicas de tela, como os avisos de descarte e seleção de alvo. Use **F1** para consultar as instruções da etapa.

## Exploração 3D

1. Pressione **U** ou **I** para selecionar o objeto interativo anterior ou seguinte na área carregada. O radar inclui objetos distantes. O NVDA anuncia o alvo e a seleção toca um som curto.
2. Escute o bipe posicional do alvo selecionado. Ele indica a direção nos canais esquerdo e direito e acelera quando você se aproxima.
3. Pressione **P** para caminhar automaticamente até o alvo. O mod mantém a câmera voltada para ele, procura desvios quando o caminho direto está bloqueado e toca os passos durante o deslocamento. Pressione **P** novamente para cancelar.
4. Ao chegar ao alcance, pressione **E**. O mod prioriza o alvo do radar, mesmo que a mira aponte para outro objeto. Se o alvo estiver fora de alcance, vale a interação padrão do jogo.

Para mover-se manualmente, use **Cima** e **Baixo** para ir para frente e para trás. Segure **Esquerda** ou **Direita** para girar a câmera e solte para parar. **J** e **L** também giram a câmera. **F5** volta a câmera para o alvo selecionado. **F2** repete a orientação disponível.

Quando a passagem está aberta, a caminhada automática pode chegar à **Porta para o bar** pelo banheiro. Em uma passagem fechada ou trancada, o NVDA lê o aviso exibido pelo jogo quando a interação o aciona.

## Revisão de textos

| Atalho | Ação |
| --- | --- |
| **Ctrl+Shift+F6** | Repete o foco. Sem um item em foco, inicia a revisão da tela. |
| **Ctrl+Shift+F7** e **Ctrl+Shift+F8** | Leem o texto anterior e o próximo da lista de revisão. |
| **Ctrl+Shift+F9** | Atualiza a lista de textos visíveis e lê o primeiro. |
| **Ctrl+Shift+F10** | Repete a dica ou aviso de aproximação disponível, ou a última fala detectada. |
| **Ctrl+Shift+F12** | Interrompe a fala do NVDA. |

## Solução de problemas

- **Sem fala ao abrir o jogo.** Verifique se o NVDA está ativo, volte o foco para a janela do jogo com **Alt+Tab** e pressione **F1**. Se continuar sem resposta, feche o jogo, execute novamente o instalador e abra o jogo pela Steam.
- **O instalador pede para fechar o jogo.** Saia pelo menu do jogo, aguarde o encerramento e tente de novo.
- **O instalador não encontra o jogo.** Na Steam, abra **Propriedades**, **Arquivos instalados**, **Explorar** para verificar se os arquivos do jogo estão disponíveis. Depois, execute o instalador novamente.
- **Acesso negado.** Execute o instalador com uma conta que tenha permissão de gravar na biblioteca Steam do jogo.
- **Falha ao buscar atualização.** Verifique a conexão e tente novamente. Se o jogo não encerrar normalmente, feche-o pelo menu e execute o instalador.
- **Conflito com o carregador.** O instalador preserva instalações existentes do UE4SS com `dwmapi.dll` e acusa configurações incompletas. Guarde uma cópia do carregador e dos mods existentes antes de corrigir a instalação.
- **Sem fala dos personagens.** Verifique **Legendas** na aba **Pukey Access**. A opção controla a leitura dessas falas.
- **P para antes do alvo.** Ouça o aviso do NVDA. Portas fechadas e trechos sem uma rota transitável podem exigir uma interação ou deslocamento manual.

A validação cobriu o menu inicial, as configurações, o primeiro duelo e interações da exploração. As demais rotas, todas as cartas e a linha braille física ainda precisam de validação. Textos inseridos em imagens ou vídeos podem ficar fora da revisão.

## Remoção

1. Feche o jogo. Na pasta de instalação do jogo, abra `PUKEY_GODDESS_SHOT_TRICK\Binaries\Win64\ue4ss\Mods`.
2. Mova a pasta `PukeyAccess` para fora de `Mods` ou exclua essa pasta para remover o mod.
3. Se houver a linha `PukeyAccess : 1` no arquivo `mods.txt`, remova essa linha e salve. Preserve as entradas de outros mods.

O UE4SS pode ser compartilhado por outros mods. Deixe o carregador instalado se ele for usado por eles. Se quiser apagar também as preferências do Pukey Access, remova `%LOCALAPPDATA%\PukeyAccess.ini`.

## Conteúdo e créditos

- **PukeyAccess-Installer.exe** é o instalador para Windows. **PukeyAccess-Windows-x64.zip** é o pacote que ele e o atualizador do jogo baixam automaticamente.
- **mod/PukeyAccess** contém os scripts Lua do mod. **dist/auto** contém a ponte de início automático com os dois sinais sonoros integrados.
- O sinal de seleção usa o áudio `zone.ogg`, fornecido para o projeto. O sinal de proximidade usa **Multimedia Internet CD-Rom Flash Beep Electronic 19**.
- O UE4SS, versão `v4.0.0-49-gb35c8f21`, acompanha seu arquivo de licença em `dist/loader/ue4ss/LICENSE`.
- O NVDA Controller Client x64 2026.3 acompanha a documentação e a licença em `dist/NVDA-readme.md` e `dist/NVDA-license.txt`.
