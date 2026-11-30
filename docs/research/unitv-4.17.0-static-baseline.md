# UniTV 4.17.0 — baseline estático

Análise em 2026-11-30 do APK fornecido pelo operador. Sem instalação,
autenticação, execução, captura de tráfego ou alteração do provider IA TV.

## Identidade observada

- Arquivo: `unitv apk.apk`, 36.145.752 bytes.
- SHA-256: `EA884EF8C61D7D290C577470894F7E5F6130CBEB1C1BC16B4A1A7BF10B25CD70`.
- Package: `com.global.unitviptv`.
- Versão: `4.17.0`, versionCode `41700`.
- minSdk 19; targetSdk 33; compileSdk 34.
- Activity inicial/Leanback: `com.interactive.brasiliptv.ui.activity.WelcomeActivity`.
- Bibliotecas funcionais nativas nas ABIs `armeabi-v7a` e `arm64-v8a`.

## Estrutura observada

O APK inclui `libijkplayer.so`, `libijksdl.so`, `libijkffmpeg.so` e
`libranger-jni.so`, além de bibliotecas de diagnóstico/analytics.
Isso identifica componentes presentes, sem provar qual deles é utilizado
por um canal específico ou qual protocolo chega ao player em execução.

O DEX principal tem apenas 13.620 bytes. Há `assets/ijiami.dat`,
`assets/ijiami.ajm`, bibliotecas `libexec.so`/`libexecmain.so` e componente
`s.h.e.l.l.A`: evidências de empacotamento Ijiami. As bibliotecas x86/x86_64
encontradas nos assets pertencem ao loader; não demonstram suporte x86
do conjunto de bibliotecas de reprodução.

O namespace da activity e o componente ranger são indícios de relação técnica
com o Brasil TV investigado anteriormente. Não provam equivalência de
servidores, credenciais, contratos ou catálogo.

## Permissões declaradas

Incluem internet, estado de rede/Wi-Fi, wake lock, acesso a armazenamento,
solicitação de instalação de pacotes, notificações e identificação de anúncios.
Permissões declaradas não comprovam concessão nem uso efetivo. Não foi
concedida nenhuma permissão durante esta análise.

## Ainda não comprovado

Não foram extraídas listas de canais, endpoints operacionais, tokens ou URLs
de reprodução. O relato de canais funcionando pertence ao operador e não
foi reproduzido nesta análise.

Próxima etapa: observar startup em dispositivo ARM autorizado, entregar login
ao operador quando necessário e, após confirmação, observar de forma sanitizada
dois canais: seleção → resource → ranger/core → socket/URL → protocolo/MIME →
primeiro frame. Não registrar credenciais nem modificar IA TV com suposições
derivadas apenas de strings ou bibliotecas presentes no APK.
