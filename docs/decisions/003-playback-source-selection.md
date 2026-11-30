# Seleção de fonte de reprodução no Android TV

Data: 2026-11-30.
Branch: `feature/playback-source-contract-hardening`.

## Contexto

O backend já declara `protocol`, `variants` e `expiresAt`, mas o Android
utilizava apenas `url` e `mimeType`. A alteração aplicada pelo operador foi
revisada para consumir esses campos sem modificar o provider.

## Decisão

- Validar a expiração antes de criar o player. Expiração inválida ou atingida
  resulta em SOURCE_ERROR.
- Ordenar variantes por prioridade numérica crescente, com ID como desempate.
- Selecionar a primeira URL HTTP(S) válida, sem credenciais embutidas ou fragmento.
- Usar a URL legada apenas quando não há variantes. Uma lista declarada que
  contenha somente URLs inválidas não autoriza fallback para a URL legada.
- Mapear HLS, DASH, MPEG_TS e MP4 para seus MIME types; nos demais casos,
  preservar o MIME informado pelo backend. Não resolver LOCAL_GATEWAY aqui.
- Preservar parâmetros de query da URL, incluindo sua codificação.
- Manter looping somente para demonstração ao vivo selecionada como MP4.

## Limites

Todas as variantes compartilham o protocolo/MIME da resposta, conforme o
contrato atual. Cabeçalhos de variantes não são encaminhados. Não há renovação
de autenticação, descoberta de endpoints, descriptografia, seleção automática
de qualidade por banda nem troca de variante após erro de rede.

Os testes unitários verificam seleção e compatibilidade de desserialização;
não comprovam reprodução real de HLS/DASH/MPEG-TS nem chegada ao primeiro frame.
Esses testes continuam dependentes de fontes de teste e dispositivo disponíveis.

## Validação local

Em 30/11/2026, `testDebugUnitTest lintDebug assembleDebug` terminou com
BUILD SUCCESSFUL (18m10s). Foram executados 33 testes, incluindo nove do seletor,
sem falhas ou erros. APK debug gerado em
`apps/android-tv/app/build/outputs/apk/debug/app-debug.apk`.
Não foi executado teste de reprodução no celular ou na TV nesta revisão.
