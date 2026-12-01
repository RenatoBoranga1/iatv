package com.titan.ranger;
public class JniHandler {
 public JniHandler() {}
 public String Callback(String method, String argument) {
  android.util.Log.i("IATVCoreProbe", "CALLBACK_PRESENT argsLength="+(argument==null?0:argument.length()));
  return "";
 }
}
