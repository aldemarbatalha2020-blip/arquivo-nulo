# Arquivo Nulo

Jogo cooperativo da Aldemar Studios. O aplicativo Godot é independente do servidor Node.

## Rodar o servidor
Node.js 22+: `npm ci`, `npm test` e `npm start`. Por padrão escuta em :8787; no Render usa a variável PORT. O endpoint /health deve responder com ok:true e protocol:1.

## Jogar no Render
Escolha **Free** e informe a URL HTTPS do serviço no campo **Servidor** do menu de cada aplicativo. Um jogador cria a sala e o outro entra com seu código. O primeiro acesso após inatividade pode demorar. O estado das salas é temporário e some se o processo reiniciar. Não é preciso compartilhar código-fonte publicamente para publicar o serviço.

## Mira Fantasma
O app abre direto em **Mira Fantasma**. Crie uma arena e compartilhe
o código de sete caracteres com outro jogador que também esteja nesse modo.
São quatro rodadas, com dois turnos de mira por pessoa. Em cada rodada,
há 6 segundos para escolher um abrigo e até 22 segundos para a busca.
Durante a busca, o agente escondido pode trocar para um abrigo vizinho.
Quem está com a mira tem quatro pulsos de luz; encontrar o agente vale
de 75 a 100 pontos (quanto mais rápido, melhor). Escapar vale 60.
A pontuação é calculada no servidor e a revanche exige aceite dos dois.
A missão cooperativa original está preservada no código e no servidor, mas não faz parte desta edição do aplicativo.


## Mira Fantasma 3D — Terminal 07 (2.0)
O Godot abre diretamente em **Terminal 07**, uma arena original de ação em
terceira pessoa. Jogue contra um bot sem conexão ou crie uma sala 3D para
dois. São quatro rodadas, com alternância entre marcar o rival com pulsos
e se esconder nos corredores do porto. Os modelos, materiais e iluminação
foram feitos para este jogo; não contém arquivos de Free Fire.

No PC: WASD, Shift, mouse, Q para o visor, Espaço para pular e clique ou F
para o pulso. No Android: arraste à esquerda para andar e à direita para
olhar; os botões embaixo controlam pulo, visor e pulso.

**Godot 4.7.2**: importe `client/project.godot` e pressione F6 para
executar a cena selecionada ou F5 para abrir o jogo. A API antiga do duelo
por setores continua disponível para o APK 1.3. A nova usa `/arena3d/`.

Verificação local: `npm test`. Para o teste com dois clientes Godot, inicie
`npm start` e execute `ARQUIVO_NULO_API=http://127.0.0.1:8787 godot
--headless --path client --script "$(realpath tests/arena-client.gd)"`.


## Operador 09 — 2.1
A versão 2.1 troca a figura procedural da arena por uma malha humana
texturizada de **Microsoft Rocketbox**, com esqueleto e clipes de repouso,
caminhada e corrida. O jogo usa duas cores de uniforme, visor dinâmico e
uma indicação de controle por toque. O cenário ganhou chapas de metal,
sinalização e silhueta de equipamento portuário. As regras, controles de
duelo e API continuam compatíveis com a versão 2.0.

Créditos: **Microsoft Rocketbox Avatar Library**, © Microsoft 2020,
[M.I.T.](client/models/ROCKETBOX_LICENSE.txt).
[Origem](https://github.com/microsoft/Microsoft-Rocketbox). O modelo
Male_Adult_09 e as animações masculinas de repouso, caminhada e corrida foram
convertidos para glTF, com clipes ajustados ao esqueleto e uniformes adaptados
para o Terminal 07. Nenhum recurso de Free Fire foi utilizado.
