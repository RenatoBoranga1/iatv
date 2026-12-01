# UniTV — avanço nativo e cache, 2026-11-30

Complementado em 2026-12-01; as coletas anteriores mantêm sua data original.

## Estado real

- 358 nomes distintos observados pela UI, em `unitv-visible-channels.csv`.
  Inventário parcial: não garante todos os canais, ausência de duplicação
  semântica, ou validade dos números como IDs. Fontes e IDs backend vazios.
- Banco externo `xxl-live.db` consultado somente em RAM: 2.856 registros de
  EPG, 408 códigos distintos de canal. Esses totais NÃO são equivalentes ao
  total contratado/disponível de canais. Não há URLs de vídeo nessa estrutura.
- Provider IA TV não foi alterado: nenhuma fonte de vídeo foi recuperada.
- Documentos e scripts desta continuação são locais. Push anterior bloqueado
  por revisão automática de divulgação pública; não contornar esse bloqueio.

## Biblioteca ARM64 descompactada e verificada

O arquivo original `lib/arm64-v8a/libranger-jni.so` tem 7.989.184 bytes.
As seções ELF declaradas são inconsistentes. O UPX 5.2.1 inicialmente respondeu
`NotPackedException`. Há um rodapé UPX em 7.988.544, terminado em 7.988.580;
604 bytes ficam depois dele. O overlay do rodapé aponta para 3.263.004.

Uma cópia de análise delimitada ao fim desse rodapé passou em `upx -t` [OK]
e `upx -d`. Resultado: 9.858.152 bytes, SHA-256
`FFC8BED5C41D3B5118E1DDBC4D2659B1DD731FA9474B106991FA3475A6CD2A51`.
Nenhuma alteração no APK original ou no aplicativo instalado. Não executar
essa biblioteca no computador: o uso aqui é somente análise estática.

Ferramenta obtida da [release oficial UPX 5.2.1](https://github.com/upx/upx/releases/tag/v5.2.1).
ZIP win64 SHA-256 observado:
`EABC6792A347D45E945BE7748423E7868FD01B0D2BCAA2F4B1031FD71FF69BDA`.
A interpretação do rodapé foi orientada por
[p_unix.cpp da mesma versão](https://github.com/upx/upx/blob/v5.2.1/src/p_unix.cpp).

Reprodução: `scripts/prepare-unitv-native-analysis.ps1 -Apk <apk> -Upx <upx.exe>`.
O script confere hash do APK, layout exato, integridade UPX e hash de saída.
Binários ficam em `runtime-private/`, já ignorado pelo Git; UPX em `.tools/`.
Esses arquivos não estarão disponíveis por git clone. Recriar a partir do APK.

## Interface nativa descoberta

`Call(JNIEnv*, jobject, jstring, jstring)` em 0x3c0178 encaminha as duas
strings para 0x5f7cf4 e retorna uma string Java. Não equivale a endpoint HTTP.
O inicializador estático entre 0x5f7d34 e 0x5f914c transforma 347 bytes de
constantes via XOR. Um interpretador limitado reproduziu essas transformações
sem executar a biblioteca, e emite somente identificadores curtos.

Executar `scripts/inspect-unitv-dispatcher.ps1 -Library <unpacked.so>
-Objdump <llvm-objdump.exe>`. O hash de entrada é obrigatório/exato.
Resultado sanitizado em `unitv-static-dispatcher-identifiers.json`.

Identificadores incluem Init, GetVersion, GetWallTime, GetDebugInfo, GetStatus,
PrepareProgram, StopProgram, PrepareFile, StopFile, PrepareCast, StopCast,
DoHttp, CancelHttp e OnPlayBuffer. Campos incluem name, instance, data,
method, headers, body, session e url. São nomes, não valores nem contratos
validados. Nenhum segredo estático foi emitido pelo filtro de identificadores.

Rastro estático de PrepareProgram:

- Nome em endereço virtual 0x907144, comparação em 0x5f9580.
- Relocações da tabela em 0x904ac8/0x904ad0 apontam para 0x5f9598/0x5f9850.
- Ramo 0x5f9850 consulta `instance` (0x907124).
- Tabela 0x904b18/0x904b20 aponta para 0x5f98bc/0x5f9a50.
- Ramo 0x5f9a50 referencia `name` e `instance`.

Ainda não foi reconstruído o formato integral dos argumentos/retorno nem
associada essa chamada a um canal real. Objdump rotula funções internas sem
símbolos pelo símbolo anterior (por exemplo Seek+offset): não interpretar
esse rótulo como o nome real dessas funções.

## Cache externo do app

Diretório app-owned `/sdcard/Android/data/com.global.unitviptv/files/Documents`.
Não foram lidos Properties, dados de ativação ou arquivos de outros apps.

`xxl-live.db` tem tabela channel_epg com id, channel_code, epg_date, epg_json.
O JSON é lista de endTime, programName, remark e startTime. A amostra de cinco
códigos tem 32 caracteres, sem aparência de nome humano. Nenhum código ou
EPG completo foi emitido; somente schema/contagens. `node:sqlite` do Node
24.18.0 permite deserialize em `:memory:`, dispensando cópia do banco no disco.
Script: `inspect-unitv-live-db.cjs <adb> <serial>`.

Os caches column_data_10001, column_data_10002, column_data_10006,
cache_key_recommend e um arquivo de nome numérico têm camadas HEX → Base64
→ binário. A primeira hipótese de Base64 direto foi corrigida ao detectar HEX.
O arquivo slb é Base64 → binário. O binário final não é JSON UTF-8 nem GZIP;
o algoritmo seguinte não foi identificado. Não afirmar AES/DES só pelo tamanho.
Script `inspect-unitv-catalog-cache.cjs` examina formatos/chaves em memória,
sem salvar valores. O nome numérico é específico desta sessão/versão: não
presumir significado nem generalizá-lo para outros aparelhos.

## Limite da coleta UI

Durante a rolagem, a lista desapareceu e o script parou antes de enviar novo
gesto. Havia diálogo com quatro campos de código; nenhum campo foi lido.
O botão Cancelar foi usado e foram observados controles da área de ativação/
conta. Não foi determinada a causa dessa navegação. Não chamar isso de bloqueio
parental ou expiração comprovada. O launcher normal recuperou a Home; outra
coleta parou novamente quando a lista desapareceu. Nenhuma credencial foi
preenchida, capturada ou persistida. Não automatizar entrada de códigos.

## Próximo trabalho concreto

1. Prosseguir no rastro estático PrepareProgram e seus parâmetros; manter
   separação entre inferência e contrato observado.
2. Identificar a rotina que lê/decodifica o cache HEX/Base64, sem buscar
   credenciais em Properties ou na conta do operador.
3. Obter ligação entre os códigos EPG, nomes públicos e recursos de playback.
4. Observar uma chamada real no aparelho antes de implementar provider.
5. Só depois testar dois canais na IA TV com fonte/MIME confirmados, e então
   expandir o catálogo. Não cadastrar mídia demonstrativa como canal real.

## Ponte JNI confirmada estaticamente em 2026-12-01

O modo `-Initializer jni` do interpretador recupera 320 bytes do inicializador
de JNI_OnLoad (0x3be1fc–0x3bf3e8). Classe identificada:
`com/titan/ranger/JniHandler`. O código procura construtor `()V` e método
`Callback` com assinatura `(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;`.
O resultado sanitizado está em `unitv-static-jni-identifiers.json`.

O modo `-Initializer registration` recupera 27 bytes em 0x3bf9f0–0x3bfb74:
classe `com/titan/ranger/NativeJni`. O código chama a entrada RegisterNatives
com uma função. Relocações da tabela 0x8d75c8 ligam:

| Campo | Endereço/alvo |
| --- | --- |
| nome | 0x151215 → Call |
| assinatura | 0x151784 → (Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String; |
| função | 0x3c0178 |

Resultado: `unitv-static-registration-identifiers.json`. Há uma ponte de duas
vias entre Java e o core. Não foi determinado que tipos de mensagens percorrem
Callback durante um canal real. Não confundir nomes nativos com API HTTP.

## ARM32: tentativa separada ainda não validada

A variante usada pelo Samsung não foi descompactada com integridade aprovada.
Na cópia de análise, o rodapé candidato começa em 3.476.660 e termina em
3.476.696; overlay 958.428. Três assinaturas alteradas de compressão foram
localizadas no rodapé e nos offsets 958.420 / 2.989.893. Restaurar essas
assinaturas em uma cópia fez o UPX avançar, mas ele rejeitou o candidato com
`CantUnpackException: ElfXX_Ehdr corrupted`. Não usar essa cópia como biblioteca
válida e não alegar equivalência de endereços/contratos com a variante ARM64.

## Verificação de dispositivo em 2026-12-01

Samsung continua listado no ADB. A nova tentativa de coleta parou na primeira
hierarquia por ausência de mLvChannelList, sem enviar gesto. Nenhum login,
instalação modificada, alteração de sessão ou teste de playback IA TV foi feito.
