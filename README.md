# casseb-phone

Jogo mobile multiplayer de telefone sem fio com desenhos, feito em Flutter.

## Regras do jogo

1. De 2 a 8 jogadores, cada um no seu aparelho. Uma pessoa cria a sala e passa o código de 5 caracteres aos outros.
2. O anfitrião começa a partida quando há pelo menos 2 jogadores online.
3. Rodada 1: cada jogador escreve uma frase (60 s).
4. Rodadas seguintes: quem recebe uma frase a desenha (90 s); quem recebe um desenho escreve o que acha que ele representa (60 s). As sequências circulam entre os jogadores, e cada um nunca recebe a mesma sequência duas vezes.
5. A partida tem o maior valor entre 3 e o número de jogadores em rodadas. Rodada par é texto, rodada ímpar é desenho.
6. Texto de 1 a 80 caracteres. Quem não entrega a tempo (mais 5 s de tolerância) fica com `(sem resposta)` ou com um desenho em branco, e a partida segue.
7. Ao fim, o álbum mostra cada sequência, com o autor de cada cartão, para ver como a frase inicial se transformou. O anfitrião passa de sequência em sequência e pode jogar de novo.

## Tecnologia

- Flutter / Dart (somente Android).
- Firebase no plano gratuito (Spark): Authentication anônimo, Realtime Database e Crashlytics.
- Fontes com licença OFL, incluídas no repositório: Caveat Brush (títulos) e Atkinson Hyperlegible (texto).

## Como rodar

```
flutter pub get
flutter test
flutter run
```

Para testar com duas instâncias, abra dois emuladores Android (ou um emulador e um aparelho) e rode `flutter run -d <id>` em cada um. O app já traz a configuração do Firebase e as regras do banco já estão publicadas. Gerar o APK: `flutter build apk --release`.

## Comunicação entre os aparelhos

- **App ↔ Realtime Database.** Todo o estado de uma partida fica em `rooms/{código}`. Cada aparelho escuta a sala e desenha a tela conforme o `status` (`lobby`, `playing` ou `album`). Não existe servidor próprio.
- **Transações.** Não há um "dono" da partida. Quem detecta que todos entregaram (ou que o tempo e a tolerância acabaram) tenta avançar a rodada numa transação que confere a rodada esperada: se dois aparelhos tentam juntos, só um avança. Cada entrega é gravada com transação que não sobrescreve uma entrega existente, então uma resposta atrasada não apaga nada.
- **Hora do servidor.** O fim de cada rodada é calculado com a hora do servidor (`serverTimeOffset`), então um celular com o relógio errado não distorce o cronômetro.
- **Presença.** A cada conexão o app registra `onDisconnect` para marcar o jogador como offline e só depois o marca como online. Se o jogador cair e voltar, continua sendo o mesmo jogador (mesmo `uid` anônimo). Se o anfitrião sair, o primeiro jogador online que entrou na sala assume.

## Crashlytics

O Crashlytics registra tipo, hora, versão do app, aparelho, stack trace e chaves personalizadas (`room`, `roomStatus` e `round`, sem nome nem texto de jogador).

- **Crash:** o app fecha. Em debug, o botão **Forçar crash** do início provoca um.
- **Erro não fatal:** o erro é tratado, o app continua funcionando e a ocorrência é enviada mesmo assim. Em debug, o botão **Registrar erro não fatal** provoca um. O app também registra falhas de conexão e de envio dessa forma.
- **Evento de uso:** registra que uma ação aconteceu (por exemplo, "partida iniciada"); não é uma falha e não aparece no Crashlytics.

O painel de teste só aparece em ambiente de desenvolvimento.

## Integrantes

- Yago Schnorr
- Carlos Silva
- Gabriel Miranda
- João Silva
