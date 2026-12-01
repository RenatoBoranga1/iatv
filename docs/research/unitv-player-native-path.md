# UniTV — ligação estática ranger → IJK, 2026-12-01

## Resultado

Foi identificada uma integração explícita entre o IJK distribuído no APK e
libranger-jni.so. Não se trata apenas de duas bibliotecas presentes no pacote.
O player carrega o ranger e resolve funções de leitura dinamicamente.
Isso ainda não prova qual modo está ativo no SBT ou em outro canal real.

Biblioteca examinada: `lib/arm64-v8a/libijkplayer.so` do APK cujo hash consta
do baseline. SHA-256 da biblioteca:
`4e3f9c77ccc6920cc3b079dc985e0252bec8cca7df17d5dcb683b8e51d408d86`.

## Evidências verificadas no binário

| Evidência | Endereço ARM64 |
| --- | --- |
| Literal libranger-jni.so | 0x136ea |
| Preparação do argumento e chamada dlopen | 0x31f84–0x31f90 |
| Método JNI _setSharedBuffer, assinatura (J)V | tabela 0x4eb48; função 0x335c4 |
| JNI encaminha long + handle da biblioteca a ijkmp_set_shared_buffer | 0x33628–0x33638 |
| ffp_set_shared_buffer grava contexto/handle no estado do player | 0x20080 |
| Resolução dlsym de Read | 0x27248–0x27254 |
| Resolução dlsym de ReadAtOffset | 0x27304–0x27310 |
| Resolução dlsym de GetFileSize | 0x2731c–0x2732c |

O caminho de leitura depende do campo em offset 0x68c. A tabela de opções
identifica esse campo como `live_mode` e 0x6a4 como `avio`. Quando o ramo
observado de live_mode é não zero, o código resolve Read; no outro ramo,
ReadAtOffset. São ramos estáticos, não valores coletados durante playback.

`ffp_set_shared_buffer` armazena o argumento de contexto em 0x6d0 e o handle
de biblioteca em 0x6a8. O caminho GetFileSize usa esse contexto. Não inferir
que o argumento JNI long seja um ID de canal, socket, porta ou URL.
Nenhum valor real desse argumento foi capturado.

Resultado reproduzível das opções e registro JNI:
`unitv-static-player-bridge.json`, gerado por
`scripts/inspect-unitv-player-options.cjs <libijkplayer-arm64.so>`.
O script exige o hash exato antes de interpretar offsets.

## Implicação para IA TV

A hipótese de extrair apenas uma URL HTTP não cobre todos os caminhos
presentes neste player. Há um caminho de leitura nativa via contexto/handle.
Um contexto do processo UniTV não deve ser tratado como fonte compartilhável
com o processo IA TV. A integração exige compreender a criação e o lifecycle
desse contexto, ou confirmar uma saída HTTP utilizável de forma independente.

Não adicionar um provider baseado apenas nos nomes PrepareProgram, Read ou
nos listeners HTTP. Ainda falta observar:

1. qual recurso representa o canal selecionado;
2. quais argumentos e respostas reais percorrem NativeJni.Call e Callback;
3. de onde vem o valor passado a _setSharedBuffer;
4. se live_mode/avio estão ativos nesse canal;
5. formato/MIME efetivo e primeiro frame na IA TV.

As respostas HTTP locais com Server ranger continuam evidência separada.
Não foi demonstrado que esses listeners entregam o vídeo consumido pelo IJK.

## Estado do ambiente

O APK saiu do caminho original de Downloads. Foi recuperado somente o
base.apk instalado via ADB para `runtime-private/unitv-installed.apk`.
O SHA-256 é exatamente igual ao original do baseline. Não foram copiados
dados de conta ou sessão. Esse APK é ignorado pelo Git e não será publicado.

O banco EPG foi novamente consultado em memória: PRAGMA quick_check retornou
ok, com 408 códigos distintos e 2.856 registros. Resultado sanitizado em
`unitv-epg-schema-summary.json`. O banco bruto não foi salvo.

Scripts Node passaram em node --check; os três scripts PowerShell passaram
no parser sem erros. O preparador confirmou o hash da biblioteca ARM64
descompactada existente. Esses checks não são testes de reprodução.
