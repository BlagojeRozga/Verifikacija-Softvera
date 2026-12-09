package rs.matf.vs;

import java.io.IOException;
import java.io.StringReader;
import java.io.StringWriter;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;

import org.apache.commons.csv.CSVFormat;
import org.apache.commons.csv.CSVParser;
import org.apache.commons.csv.CSVPrinter;
import org.apache.commons.csv.CSVRecord;

/**
 * A/B provera hipoteze iz JFR snimka: CSVPrinter.print(Object) uzima ReentrantLock
 * za SVAKU vrednost (oko 9% CPU uzoraka u ISPIS fazi, bez ijednog dogadjaja cekanja).
 *
 *   A: CSVPrinter.printRecord(...)          - lock po vrednosti (~44 po zapisu) + lock po zapisu
 *   B: CSVFormat.printRecord(Appendable,..) - jedan synchronized po zapisu
 *
 * Oba puta pisu u StringWriter; proverava se da je izlaz identican.
 */
public final class PrinterAB {

    private PrinterAB() {
    }

    public static void main(final String[] args) throws IOException {
        final String sadrzaj = Files.readString(Path.of(args[0]), StandardCharsets.UTF_8);
        final int krugova = args.length > 1 ? Integer.parseInt(args[1]) : 10;

        final List<List<String>> zapisi = new ArrayList<>();
        try (CSVParser p = CSVParser.parse(new StringReader(sadrzaj),
                CSVFormat.DEFAULT.builder().setDelimiter('^').get())) {
            for (final CSVRecord r : p) {
                zapisi.add(r.toList());
            }
        }

        long najboljeA = Long.MAX_VALUE;
        long najboljeB = Long.MAX_VALUE;
        boolean isti = true;
        for (int k = 0; k < krugova; k++) {
            long t = System.nanoTime();
            final StringWriter a = new StringWriter(1 << 24);
            try (CSVPrinter printer = new CSVPrinter(a, CSVFormat.DEFAULT)) {
                for (final List<String> z : zapisi) {
                    printer.printRecord(z);
                }
            }
            najboljeA = Math.min(najboljeA, System.nanoTime() - t);

            t = System.nanoTime();
            final StringWriter b = new StringWriter(1 << 24);
            for (final List<String> z : zapisi) {
                CSVFormat.DEFAULT.printRecord(b, z.toArray());
            }
            najboljeB = Math.min(najboljeB, System.nanoTime() - t);
            isti &= a.toString().equals(b.toString());
        }
        // Uzimamo NAJBOLJI krug: prvi krugovi su JIT zagrevanje, a najbolji je najmanje "zasumljen".
        System.out.printf("Zapisa: %d, krugova: %d (najbolji krug)%n", zapisi.size(), krugova);
        System.out.printf("A  CSVPrinter.printRecord        %5.0f ms%n", najboljeA / 1e6);
        System.out.printf("B  CSVFormat.printRecord         %5.0f ms%n", najboljeB / 1e6);
        System.out.printf("A/B = %.2fx, izlaz identican: %b%n", (double) najboljeA / najboljeB, isti);
    }
}
