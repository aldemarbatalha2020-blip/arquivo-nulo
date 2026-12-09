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
