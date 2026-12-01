# Sonda local de carregamento JNI — 2026-12-01

Aplicativo experimental separado: com.iatv.coreprobe. Não é o player IA TV.
Não possui permissão INTERNET; não importa sessão, conta ou cache do UniTV.
JniHandler.Callback retorna string vazia: é um stub diagnóstico, não SDK completo.

Resultado executado no Samsung ARM32: CORE_LOADED, VERSION_REPLY_PARSED,
VERSION_REPLY_KEYS=err,res. A chamada GetVersion usa `{}` como argumento
sintético de teste local; não foi capturada do aplicativo original e não é
contrato de autenticação ou playback. Os valores retornados não são logados.
O campo err ainda não foi interpretado; JSON parseável não equivale a sucesso
de inicialização de uma sessão de conteúdo.

Fontes preservadas nesta pasta. APK, classes e DEX de trabalho ficam em
runtime-private/core-probe e não são versionados. As bibliotecas originais
armeabi-v7a/libranger-jni.so e libc++_shared.so são extraídas do APK de hash
EA884EF8C61D7D290C577470894F7E5F6130CBEB1C1BC16B4A1A7BF10B25CD70;
não distribuir os binários no repositório público.

Build executado com JBR do Android Studio, android-35/android.jar e build-tools
35.0.0: javac --release 8, d8 --min-api 26, aapt package, inclusão de classes.dex
e das duas bibliotecas em lib/armeabi-v7a, assinatura com keystore Android debug.
Houve warnings de nível Java 8 obsoleto; compilação, assinatura, instalação e
startup concluíram. Não alterar/reassinar o APK original nem sobrescrever seu
pacote. A sonda não executa Init ou PrepareProgram, não reproduz mídia e não
valida qualquer acesso gratuito/vitalício.

Próximo passo: compreender configuração e callbacks reais necessários ao core
e criar o contexto no mesmo processo do consumidor de mídia. Não passar um
endereço obtido no UniTV original para o processo IA TV.
