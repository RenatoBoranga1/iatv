# Retomada no Codex — IA TV / UniTV

Atualizado em 2026-11-30. Leia este arquivo antes de continuar em outro PC.

## Atualização prioritária — 2026-12-01

Último avanço: sonda separada com.iatv.coreprobe instalada no Samsung, sem
permissão INTERNET. O core ARM32 original carregou (CORE_LOADED), e a chamada
diagnóstica local GetVersion retornou JSON com campos err/res. Valores não
foram emitidos nem interpretados como autenticação bem-sucedida. Leia
scripts/unitv-core-probe/README.md; as fontes estão preservadas nessa pasta.
O aplicativo original não foi substituído. A rede voltou antes desta etapa.
O ADB comum continua sem acesso à memória do UniTV: run-as nega por não ser
debuggable; /proc/PID/maps retorna Permission denied; su não localizado.
Não repetir essas verificações esperando capturar o contexto original.

GetFileSize do ranger ARM64 dereferencia o primeiro argumento em offset 0xf8
(instrução 0x4a47a4), reforçando que o contexto consumido é memória do processo,
não uma URL ou ID que possa ser reutilizado diretamente entre aplicativos.

Leia primeiro `unitv-native-and-cache-progress.md`: ele contém os avanços
posteriores à descoberta de portas HTTP. Não reiniciar pelas sondagens à raiz.
Depois leia `unitv-player-native-path.md`: há ligação explícita IJK → ranger
via dlopen/dlsym e `_setSharedBuffer(long)`, ainda sem argumentos reais.

- Biblioteca ARM64 descompactada com teste de integridade UPX aprovado.
- Scripts reproduzíveis de preparação e análise; binário fica ignorado em
  runtime-private e deve ser recriado no outro PC a partir do APK original.
- Classe `com/titan/ranger/NativeJni`, método Call(String,String):String.
- Ponte de retorno `com/titan/ranger/JniHandler.Callback(String,String):String`.
- Dispatcher com PrepareProgram/StopProgram, entre outros identificadores.
- 358 entradas de UI salvas em CSV, ainda parciais e sem fontes de vídeo.
- Banco EPG consultado em RAM: 408 códigos distintos, 2.856 registros.
- Cache de catálogo tem HEX → Base64 → binário ainda não interpretado.
- Player possui opções live_mode/avio e leitura nativa via Read/ReadAtOffset.
- APK original saiu de Downloads; recuperado do aparelho para
  runtime-private/unitv-installed.apk, com SHA-256 idêntico. Esse arquivo NÃO
  é versionado. Copiar o APK original de forma privada ou recuperá-lo do
  aparelho com pm path + adb pull para retomar em outro computador.
- Coleta UI em 2026-12-01 parou corretamente porque a lista não estava visível.
- Não existe integração UniTV funcional na IA TV ainda. Não transformar
  esses identificadores estáticos em endpoints ou payloads presumidos.

Próximo foco: ligação de dados Java/cache → NativeJni.Call → callback →
recurso efetivo. Os relatórios JSON registram endereços e assinaturas verificadas.

## Pedido e limites

O operador informa ser responsável pela UniTV e autoriza analisar seu APK
e seu Samsung de testes para descobrir catálogo e fontes reproduzíveis.
Só dispõe do APK. Continuar autonomamente, sem perguntas repetidas.
Não acessar o disco D:, não criar backups grandes, não fazer merge em main.
Não publicar credenciais, tokens, cookies, URLs assinadas ou dados de conta.
Não mudar o provider da IA TV com hipóteses derivadas de análise estática.
Não iniciar VOD, mobile ou redesign nesta investigação.

## Repositório e base

- GitHub: https://github.com/RenatoBoranga1/iatv
- Branch: `feature/playback-source-contract-hardening`.
- HEAD de código anterior a estes documentos:
  `486eb4169f30bd741cf20445750a4324c42e92c6` (publicado).
- Nesta máquina: `C:\Users\USER\Documents\Playground\iatv`.
- Confirmar status e HEAD antes de alterar qualquer coisa. Não resetar mudanças.
- O commit de código contém seleção de PlaybackSource/variants e testes.
  Validação anterior: 33 testes Android, lint sem erros (17 warnings), build
  debug concluído. Não equivale a teste físico da IA TV nem CI atual verificado.

## Arquivos que precisam existir na outra máquina

- APK original `unitv apk.apk`, atualmente em Downloads, não versionado.
- SHA-256 esperado:
  `EA884EF8C61D7D290C577470894F7E5F6130CBEB1C1BC16B4A1A7BF10B25CD70`.
- SDK Android / platform-tools ADB. Descobrir caminhos locais; não presumir
  os caminhos desta máquina. Não copiar caches ou emuladores para retomar.
- Samsung SM-G610M conectado por USB e autorizado para depuração.
  A sessão autenticada permanece no aparelho, não é transferida pelo Git.
  Não reinstalar, limpar dados ou encerrar a sessão desnecessariamente.

## Evidências e estado atual

Leia `unitv-4.17.0-static-baseline.md` e
`unitv-4.17.0-runtime-observation.md` nesta pasta.

APK: `com.global.unitviptv`, versão 4.17.0/41700. Samsung Android 8.1/API27,
ABI armeabi-v7a. Instalação e startup concluídos. Login realizado pelo operador.
Activity após login: `com.main.ui.activity.HomeActivity`.
DEX pequeno e assets Ijiami indicam empacotamento. Bibliotecas IJK/FFmpeg e
ranger presentes. Não se recuperou código completo nem contrato de backend.

Interface mostrou amostra de canais Universal, Warner e SONY. Warner HD foi
observado selecionado; depois operador selecionou SBT HD e confirmou imagem
e som. UI confirmou SBT HD / Chaves. Não há exportação de catálogo completo,
IDs de backend, fonte reproduzível extraída ou evento técnico de primeiro frame.

Avanço mais recente: listeners pertencentes ao UID do app responderam HTTP;
detalhes e limites constam do relatório runtime. Portas são dinâmicas.
Não associar resposta HTML a vídeo. `run-as` negado (não depurável) e leitura
de `/proc/<pid>/fd` negada. Não houve root nem modificação do APK.

## Próxima sequência útil

Atualização da continuação: duas portas dinâmicas (48493 e 35096 na amostra)
responderam HTTP 400 com ranger no cabeçalho Server. Isso é evidência de runtime
mais forte que apenas a biblioteca no APK. GET / não revelou catálogo ou
playlist. Não repetir sondagens à raiz esperando obter uma fonte: o próximo
elo necessário é a requisição efetiva canal/resource usada pelo player.
Ver detalhes no fim do relatório runtime. SBT HD continuava selecionado.

O commit local 76b198f contém a primeira versão destes documentos. Seu push
foi bloqueado pela revisão automática porque o repositório é público e não
há autorização específica para divulgar os relatórios de engenharia reversa.
Não contornar o bloqueio nem presumir que estes arquivos chegaram ao GitHub.
Esta continuação também permanece local até resolver essa publicação.

1. Conferir Git, hash do APK e `adb devices`; descobrir serial localmente,
   sem gravá-lo nos documentos. Confirmar app instalado/processo em execução.
2. Descobrir UID atual com metadados do pacote; não reutilizar cegamente
   UID 10197 ou PID da sessão anterior.
3. Ler `/proc/net/tcp`, tcp6, udp e udp6 filtrando pelo UID **antes** de emitir
   saída. Registrar só listeners/estados, sem endereços remotos ou dados alheios.
4. Observar seleção de canal e mudanças nas portas/atividade do player.
   A hierarquia UI pode ser lida com uiautomator --compressed em memória;
   emitir somente controles mTvChannelName/mTvNumber/mTvChannel/mChannelEpg/
   mChannelTime. Não salvar hierarquia completa ou tela de login.
5. Se investigar serviços locais, usar somente portas realmente observadas,
   testes limitados e encaminhamentos ADB temporários removidos em finally.
   Não adivinhar endpoints nem enviar credenciais. HEAD / já foi testado.
6. Investigar interfaces nativas e sinais de runtime acessíveis para correlacionar
   canal → resource → ranger/core → socket/URL → protocolo/MIME → primeiro frame.
   Não confundir suporte a um protocolo no binário com uso real pelo canal.
7. Salvar somente conclusões sanitizadas, separar observação de inferência e
   documentar bloqueio exato se a correlação não ficar acessível.

Logs devem ser restritos ao PID do app e filtrados em memória; nunca emitir
linhas brutas com segredos. Não capturar credenciais durante preenchimento.
Não foi configurado proxy, certificado de interceptação ou encaminhamento
ADB permanente nesta investigação.

## Prompt para colar no outro computador

> Continue a investigação autorizada IA TV/UniTV na branch
> feature/playback-source-contract-hardening do repositório RenatoBoranga1/iatv.
> Leia docs/research/CODEX-RETOMADA-UNITV.md e unitv-native-and-cache-progress.md.
> Confirme Git e o Samsung conectado antes de agir. Tenho apenas o APK;
> preserve a sessão do aparelho. Não use D:, não exponha credenciais e não
> invente contratos. Retome da ponte NativeJni.Call/JniHandler.Callback e do
> dispatcher PrepareProgram, já identificados na biblioteca ARM64 descompactada.
> Correlacione canal/cache/resource/core/fonte real, registrando os limites.
