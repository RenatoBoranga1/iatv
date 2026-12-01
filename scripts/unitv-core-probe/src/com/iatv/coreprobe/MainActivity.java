package com.iatv.coreprobe;
public class MainActivity extends android.app.Activity {
 public void onCreate(android.os.Bundle b) {
  super.onCreate(b);
  android.widget.TextView view=new android.widget.TextView(this);
  view.setText("IA TV - Core probe: loading"); setContentView(view);
  new Thread(()->{
   String status;
   try {System.loadLibrary("c++_shared"); System.loadLibrary("ranger-jni"); status="CORE_LOADED"; android.util.Log.i("IATVCoreProbe",status); String reply=com.titan.ranger.NativeJni.Call("GetVersion","{}"); org.json.JSONObject data=new org.json.JSONObject(reply); java.util.Iterator<String> keys=data.keys(); StringBuilder names=new StringBuilder(); while(keys.hasNext()){String key=keys.next();if(key.matches("[A-Za-z_]{1,32}"))names.append(key).append(",");} android.util.Log.i("IATVCoreProbe","VERSION_REPLY_KEYS="+names); status="VERSION_REPLY_PARSED";}
   catch(Throwable e){status="CORE_FAILED:"+e.getClass().getSimpleName();}
   final String result=status;android.util.Log.i("IATVCoreProbe",result);
   runOnUiThread(()->view.setText("IA TV - Core probe\n"+result+"\nNo account or playback configured."));
  }).start();
 }
}

