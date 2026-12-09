# Arquivo Nulo

Jogo cooperativo da Aldemar Studios. O aplicativo Godot é independente do servidor Node.

## Rodar o servidor
Node.js 22+: `npm ci`, `npm test` e `npm start`. Por padrão escuta em :8787; no Render usa a variável PORT. O endpoint /health deve responder com ok:true e protocol:1.

## Jogar no Render
Escolha **Free** e informe a URL HTTPS do serviço no campo **Servidor** do menu de cada aplicativo. Um jogador cria a sala e o outro entra com seu código. O primeiro acesso após inatividade pode demorar. O estado das salas é temporário e some se o processo reiniciar. Não é preciso compartilhar código-fonte publicamente para publicar o serviço.
