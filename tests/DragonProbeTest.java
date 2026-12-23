package dragonprobe;
import java.io.*;
import java.nio.file.*;
import java.util.*;
public class DragonProbeTest {
    static int flag(String c,String m) {
        return DragonProbe.classify(new StackTraceElement[]{new StackTraceElement(c,m,"private.java",123)});
    }
    public static void main(String[] args) throws Exception {
        assert flag("net.minecraft.world.chunk.storage.AnvilChunkLoader","read")==1;
        assert flag("net.minecraft.world.gen.ChunkProviderGenerate","func_73154_d")==2;
        assert flag("net.minecraft.client.renderer.WorldRenderer","func_147892_a")==4;
        assert flag("net.minecraft.entity.Entity","a")==8;
        assert flag("net.minecraft.world.World","updateLightByType")==16;
        assert flag("JinRyuu.DragonBC.Example","a")==32;
        assert flag("org.lwjgl.opengl.GL11","glBegin")==64;
        assert flag("net.minecraft.client.Minecraft","func_71407_l")==128;
        assert flag("unknown","a")==0 && DragonProbe.classify(null)==-1;
        Path dir=Paths.get(args[0]),active=dir.resolve("active"),samples=dir.resolve("samples");
        Thread.currentThread().setName("Client thread");
        Thread.sleep(450);
        assert !Files.exists(samples);
        Files.write(active,Collections.singletonList("120"));
        Thread.sleep(1800);
        Files.delete(active);
        Thread.sleep(700);
        List<String> rows=Files.readAllLines(samples);
        assert rows.size()>3;
        for(String row:rows) {
            String[] f=row.split(",");
            assert f.length==7 && f[0].equals("120") && Long.parseLong(f[1])>0;
            assert Integer.parseInt(f[2])>=0 && Integer.parseInt(f[3])==-1;
            assert Long.parseLong(f[4])>0;
            for(String x:f)Long.parseLong(x);
        }
        Thread.sleep(450);
        assert Files.readAllLines(samples).equals(rows);
        System.out.println("P10 agent startup, opt-in, numeric protocol, masks and pause passed");
    }
}
