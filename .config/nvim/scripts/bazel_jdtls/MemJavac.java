// Compiles generated sources (srcjars / .java) straight into a jar, never touching the filesystem
// for sources or classes. Used for Bazel targets whose javac action fails on macOS because two
// generated classes differ only by case (e.g. FooService vs FOOService).
//
// java MemJavac.java <out.jar> <classpath-file> <src.srcjar|src.java>...
// classpath-file: one jar path per line.

import java.io.*;
import java.net.URI;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.util.*;
import java.util.jar.*;
import java.util.zip.*;
import javax.tools.*;

public class MemJavac {
    static final Map<String, ByteArrayOutputStream> classes = new TreeMap<>();

    static JavaFileObject source(String name, String code) {
        return new SimpleJavaFileObject(URI.create("mem:///" + name), JavaFileObject.Kind.SOURCE) {
            @Override
            public CharSequence getCharContent(boolean ignore) {
                return code;
            }
        };
    }

    public static void main(String[] args) throws Exception {
        Path out = Path.of(args[0]);
        List<String> cp = Files.readAllLines(Path.of(args[1]));
        List<JavaFileObject> units = new ArrayList<>();
        for (int i = 2; i < args.length; i++) {
            String a = args[i];
            if (a.endsWith(".java")) {
                units.add(source(Path.of(a).getFileName().toString(), Files.readString(Path.of(a))));
                continue;
            }
            try (ZipFile z = new ZipFile(a)) {
                for (ZipEntry e : Collections.list(z.entries())) {
                    if (e.getName().endsWith(".java")) {
                        String code = new String(z.getInputStream(e).readAllBytes(), StandardCharsets.UTF_8);
                        units.add(source(e.getName(), code));
                    }
                }
            }
        }

        JavaCompiler javac = ToolProvider.getSystemJavaCompiler();
        StandardJavaFileManager std = javac.getStandardFileManager(null, null, StandardCharsets.UTF_8);
        JavaFileManager fm = new ForwardingJavaFileManager<>(std) {
            @Override
            public JavaFileObject getJavaFileForOutput(
                    Location loc, String className, JavaFileObject.Kind kind, FileObject sibling) {
                return new SimpleJavaFileObject(URI.create("mem:///" + className.replace('.', '/') + kind.extension), kind) {
                    @Override
                    public OutputStream openOutputStream() {
                        ByteArrayOutputStream b = new ByteArrayOutputStream();
                        classes.put(className.replace('.', '/') + kind.extension, b);
                        return b;
                    }
                };
            }
        };
        List<String> opts = List.of(
                "--release", "21", "-proc:none", "-nowarn", "-encoding", "UTF-8", "-g",
                "-cp", String.join(File.pathSeparator, cp));
        DiagnosticCollector<JavaFileObject> diags = new DiagnosticCollector<>();
        boolean ok = javac.getTask(null, fm, diags, opts, null, units).call();
        if (!ok) {
            diags.getDiagnostics().stream()
                    .filter(d -> d.getKind() == Diagnostic.Kind.ERROR)
                    .limit(20)
                    .forEach(d -> System.err.println(d));
            System.exit(1);
        }
        Path tmp = out.resolveSibling(out.getFileName() + ".tmp");
        Files.createDirectories(out.getParent());
        try (JarOutputStream jar = new JarOutputStream(Files.newOutputStream(tmp))) {
            for (var e : classes.entrySet()) {
                jar.putNextEntry(new JarEntry(e.getKey()));
                jar.write(e.getValue().toByteArray());
                jar.closeEntry();
            }
        }
        Files.move(tmp, out, StandardCopyOption.REPLACE_EXISTING);
        System.err.println("compiled " + units.size() + " sources -> " + classes.size() + " classes");
    }
}
