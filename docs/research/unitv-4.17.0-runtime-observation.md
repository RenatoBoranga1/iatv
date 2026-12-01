# UniTV 4.17.0 — observação inicial no Samsung

Data: 2026-11-30. Aparelho autorizado pelo operador: Samsung SM-G610M,
API 27, ABI armeabi-v7a. Serial omitido.

## Confirmado

- APK instalado via ADB com sucesso; startup retornou Status: ok.
- Após confirmação do operador, activity em primeiro plano:
  `com.global.unitviptv/com.main.ui.activity.HomeActivity`.
- A hierarquia da interface contém lista de canais, área de player e EPG.
- Nomes visíveis: Universal HD+, Universal UHD, Warner HD, Warner HD+,
  Warner UHD, SONY HD e SONY HD+. Isso é uma amostra visível, não uma
  exportação do catálogo completo nem seus IDs no backend.
- Canal exibido como selecionado: Warner HD. EPG visível: The Big Bang Theory.
- Logs restritos ao PID do app contêm marcadores IJK. URLs observadas foram
  resumidas em memória como HTTPS/443 remoto, sem extensão reconhecida;
  não se pode atribuí-las a catálogo, telemetria ou vídeo somente por isso.

## Não confirmado

- Primeiro frame de vídeo: não houve evento explícito identificado na amostra;
  a confirmação visual e sonora do segundo canal foi fornecida pelo operador.
- Relação canal → resource → ranger/core → socket/URL → protocolo/MIME:
  ainda não exposta pela observação disponível.

## Coleta

Hierarquia de UI e logs foram filtrados em memória. Não foram persistidos
logs brutos, screenshots, URLs, credenciais, tokens ou dados de conta. Apenas
controles de canais/EPG e indicadores técnicos foram emitidos na saída.
Nenhuma alteração foi feita no provider IA TV. Não foi executado bypass,
interceptação TLS ou extração de sessão.

## Segundo canal — troca manual confirmada

O operador selecionou SBT e confirmou imagem e som funcionando. A leitura
posterior da interface confirmou `SBT HD`, EPG `Chaves`, horário exibido
`13:40-14:45`. O app permaneceu em HomeActivity e os logs do processo
continuaram apresentando marcadores IJK (122 ocorrências na janela consultada).
Essa contagem não mede frames, qualidade, buffering ou duração da sessão.

A amostra posterior não revelou URLs ou marcadores suficientes para identificar
resource, ranger/core, porta local, protocolo ou MIME da fonte efetiva. Não
atribuir HLS, MPEG-TS ou outro protocolo apenas por haver FFmpeg no APK.

## Serviços locais — nova observação em 2026-11-30

- Processo ativo; `run-as` retorna `package not debuggable`.
- Leitura de `/proc/<pid>/fd` retorna `Permission denied`.
- Tabelas de sockets filtradas em memória pelo UID do aplicativo mostram
  listeners TCP em todas as interfaces. Portas mudam entre execuções;
  não são contratos nem configuração para IA TV.
- Na última amostra: TCP IPv4 54953, 47023 e 39900; TCP IPv6 43084.
- Teste limitado `HEAD / HTTP/1.0`, Host localhost, timeout de 2 segundos,
  por encaminhamento ADB temporário:

| Porta observada | Resposta |
| --- | --- |
| 54953 | HTTP/1.1 400; MIME não identificado |
| 47023 | HTTP/1.1 400; MIME não identificado |
| 39900 | Sem resposta dentro de 2 segundos |
| 43084 | HTTP/1.1 200; Content-Type text/html |

Os encaminhamentos criados foram removidos no bloco finally. Não foram
persistidos corpos, cabeçalhos de sessão ou URLs. A resposta HTML não prova
playlist, vídeo ou painel. HTTP 400 não prova autenticação necessária.
Nenhuma dessas portas foi atribuída ao ranger ou ao player.

Leitura de strings da biblioteca ARM `libranger-jni.so` confirmou `httpflv`,
`httpmp4`, `httpts` e `JNI_OnLoad`. Isso indica nomes presentes no binário,
não o protocolo de SBT. Busca sem distinção de maiúsculas por ranger pode
confundir `OrangeRed` no FFmpeg; esse resultado não é evidência de integração.

Bloqueio atual: falta correlação observável entre o canal selecionado, seu
resource e a entrada efetiva do player. O shell normal não tem acesso aos
descritores privados do processo e o app não permite run-as. Não foi feita
tentativa de root, alteração do APK ou captura de credenciais.

## Continuação — identificação HTTP do ranger

Na nova consulta, o UID foi novamente obtido dos metadados do pacote antes
de filtrar os sockets. Os listeners mudaram para 48493, 35096, 39900 (TCP)
e 52584 (TCP6), reforçando que não devem ser fixados no provider.

Teste limitado `GET / HTTP/1.1`, Host localhost, leitura máxima de 16 KiB,
timeout de leitura de 2 segundos, sem persistir respostas:

| Porta | Status | Evidência sanitizada |
| --- | --- | --- |
| 48493 | 400 | Marcador ranger no cabeçalho Server |
| 35096 | 400 | Marcador ranger no cabeçalho Server |
| 39900 | Sem resposta no prazo | Protocolo não determinado |
| 52584 | 200 | Content-Type text/html; sem marcador ranger |

Uma segunda consulta confirmou que ranger aparece especificamente no
cabeçalho Server das duas respostas 400. Isso associa os listeners a um
serviço que se identifica como ranger; não identifica a função de cada porta,
o resource necessário ou a requisição usada pelo player. Não foram observados
marcadores de playlist HLS/DASH nem links na resposta limitada à raiz.
O Content-Type HTML da outra porta não prova um painel ou catálogo.

A interface continuou mostrando SBT HD selecionado, agora com EPG Marisol,
14:45–15:30. A lista visível continha A FAZENDA 18 SINAL 1 a 6 e SINAL MOSAICO;
isso é outra amostra da interface, sem IDs de backend ou fontes recuperadas.
Não houve troca de canal feita pelo agente nesta etapa.

Uma amostra de até 1.500 linhas restrita ao PID continha 26 ocorrências de
ijk e nenhuma de ranger, first-frame, avformat, localhost, 127.0.0.1, m3u8,
resource ou kcptun. Ausência nessa janela não comprova ausência funcional.
Strings ARM também expõem uma assinatura JNI que recebe duas Strings e
retorna String; não foi identificado o nome do método ou seu contrato.

Estado da cadeia: canal selecionado confirmado; serviço HTTP local com
identificação ranger confirmado; elo canal/resource/requisição real ainda
desconhecido; fonte/MIME de vídeo e primeiro frame técnico não recuperados.
Todos os encaminhamentos ADB desta etapa foram removidos em finally.
