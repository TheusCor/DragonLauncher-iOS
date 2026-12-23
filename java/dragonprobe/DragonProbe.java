package dragonprobe;

import java.io.*;
import java.lang.instrument.Instrumentation;
import java.lang.management.GarbageCollectorMXBean;
import java.lang.management.ManagementFactory;
import java.util.List;

/** Java 8 only. Samples work in progress, never rewrites game or Forge classes. */
public final class DragonProbe implements Runnable {
    private final File active, samples;
    private Thread client, server;
    private long heap=-1, gcCount=-1, gcTime=-1;
    private boolean management=true;
    DragonProbe(File dir) {
        active=new File(dir,"active");
        samples=new File(dir,"samples");
    }
    public static void premain(String directory, Instrumentation unused) {
        try {
            File dir=new File(directory);
            if (!dir.isAbsolute() || !dir.isDirectory()) return;
            Thread sampler=new Thread(new DragonProbe(dir),"Dragon diagnostic sampler");
            sampler.setDaemon(true);
            sampler.setPriority(Thread.MIN_PRIORITY);
            sampler.start();
        } catch (Throwable unavailable) { /* Optional diagnostic only. */ }
    }
    static int classify(StackTraceElement[] frames) {
        if (frames==null || frames.length==0) return -1;
        int flags=0;
        for (StackTraceElement frame:frames) {
            String c=frame.getClassName(), m=frame.getMethodName();
            if (c.startsWith("net.minecraftforge.common.chunkio.") ||
                c.endsWith(".AnvilChunkLoader") || c.endsWith(".RegionFile") ||
                m.equals("loadChunk") || m.equals("func_73158_c") || m.equals("func_75815_a")) flags|=1;
            if (c.startsWith("net.minecraft.world.gen.feature.") ||
                c.startsWith("net.minecraft.world.gen.structure.") ||
                c.contains(".MapGen") || m.equals("populate") || m.equals("func_73153_a") ||
                m.equals("generateWorld") || m.equals("generateTerrain") ||
                (c.endsWith(".ChunkProviderGenerate") && (m.equals("provideChunk") || m.equals("func_73154_d")))) flags|=2;
            if ((c.endsWith(".WorldRenderer") && (m.equals("updateRenderer") || m.equals("func_147892_a"))) ||
                (c.endsWith(".RenderGlobal") && (m.equals("updateRenderers") || m.equals("func_72716_a"))) ||
                c.contains(".chunk.compile.") || c.contains(".chunk.tasks.")) flags|=4;
            if (c.startsWith("net.minecraft.entity.") || c.startsWith("net.minecraft.tileentity.") ||
                m.equals("updateEntities") || m.equals("func_72939_s")) flags|=8;
            if (m.contains("Light") || m.equals("func_147451_t") || m.equals("func_147463_c")) flags|=16;
            if (c.startsWith("JinRyuu.") || c.startsWith("mods.") ||
                c.startsWith("cpw.mods.fml.common.eventhandler.ASMEventHandler") ||
                c.startsWith("com.gtnewhorizons.") || c.startsWith("com.falsepattern.")) flags|=32;
            if (c.startsWith("org.lwjgl.opengl.") || c.startsWith("org.lwjgl.glfw.")) flags|=64;
            if (m.equals("runTick") || m.equals("func_71407_l") ||
                (c.endsWith(".MinecraftServer") && (m.equals("tick") || m.equals("func_71217_p")))) flags|=128;
        }
        return flags;
    }
    private void findThreads() {
        ThreadGroup group=Thread.currentThread().getThreadGroup();
        while (group.getParent()!=null) group=group.getParent();
        Thread[] threads=new Thread[Math.min(1024,64+group.activeCount()*2)];
        int n=group.enumerate(threads,true);
        client=server=null;
        for (int i=0;i<n;i++) {
            String name=threads[i].getName();
            if ("Client thread".equals(name) || "Render thread".equals(name)) client=threads[i];
            if ("Server thread".equals(name)) server=threads[i];
        }
    }
    private static int read(Thread t) {
        if (t==null || !t.isAlive()) return -1;
        try {return classify(t.getStackTrace());}
        catch (SecurityException unavailable) {return -1;}
    }
    // Isolate management linkage for trimmed runtimes. Counters are cumulative.
    static final class GC {
        static void collect(DragonProbe p) {
            List<GarbageCollectorMXBean> beans=ManagementFactory.getGarbageCollectorMXBeans();
            long count=0,ms=0;
            if (beans.isEmpty()) return;
            for (GarbageCollectorMXBean bean:beans) {
                long n=bean.getCollectionCount(), t=bean.getCollectionTime();
                if(n<0 || t<0)return;
                count+=n; ms+=t;
            }
            p.gcCount=count; p.gcTime=ms;
        }
    }
    private void memory() {
        Runtime rt=Runtime.getRuntime();
        heap=rt.totalMemory()-rt.freeMemory();
        gcCount=gcTime=-1;
        if (management) try {GC.collect(this);}
        catch (Throwable unavailable) {management=false;}
    }
    private int token() {
        if(!active.isFile() || active.length()>12)return 0;
        try (BufferedReader in=new BufferedReader(new FileReader(active))) {
            return Integer.parseInt(in.readLine());
        } catch (Exception e) {return 0;}
    }
    public void run() {
        try {
            while (!Thread.interrupted()) {
                int current=token();
                if (current<=0) {client=server=null; Thread.sleep(400); continue;}
                if (samples.length()>=4194304L) return;
                try (BufferedWriter out=new BufferedWriter(new FileWriter(samples,true))) {
                    int i=0;
                    do {
                        long start=System.nanoTime();
                        if(i%100==0)findThreads();
                        if(i%20==0)memory();
                        long epoch=System.currentTimeMillis();
                        int a=read(client),b=read(server);
                        out.write(current+","+epoch+","+a+","+b+","+heap+","+gcCount+","+gcTime+"\n");
                        out.flush();
                        // Back off on slow VMs rather than trying to catch up.
                        long cost=(System.nanoTime()-start)/1000000L;
                        Thread.sleep(Math.min(500,Math.max(50-cost,cost*8)));
                        i++;
                        if(i%4==0 && (token()!=current || samples.length()>=4194304L))break;
                    } while(i<8000);
                }
            }
        } catch (Throwable unavailable) { /* Fail closed without touching the game. */ }
    }
}
