package rs.matf.vs;

import java.io.IOException;
import java.io.Reader;
import java.io.StringReader;
import java.io.Writer;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;

import org.apache.commons.csv.CSVFormat;
import org.apache.commons.csv.CSVParser;
import org.apache.commons.csv.CSVPrinter;
import org.apache.commons.csv.CSVRecord;

/**
 * Opterecenje za profajliranje Apache Commons CSV pomocu JFR-a.
 *
 * Ulaz: CSV-198/optd_por_public.csv iz test resursa analiziranog projekta
 * (~9 MB, ~44 kolone, separator '^'). Fajl se jednom ucita u memoriju da
 * disk ne bi ulazio u profil; zatim se u krug izvrsavaju tri faze:
 *
 *   1. PARSIRANJE  - iteriranje kroz zapise i citanje svake kolone po indeksu
 *   2. ZAGLAVLJE   - parsiranje sa zaglavljem i pristup kolonama po imenu
 *   3. ISPIS       - CSVPrinter ispisuje sve zapise u Writer koji samo broji
 *
 * Upotreba: java -cp ... rs.matf.vs.CsvWorkload <putanja-do-csv> <sekundi>
 */
public final class CsvWorkload {

    private static final CSVFormat FORMAT = CSVFormat.DEFAULT.builder()
            .setDelimiter('^')
            .get();

    private static final CSVFormat FORMAT_SA_ZAGLAVLJEM = FORMAT.builder()
            .setHeader()
            .setSkipHeaderRecord(true)
            .get();

    /** Rezultat se "trosi" da JIT ne bi izbacio posao kao mrtav kod. */
    private static long ponor;

    private CsvWorkload() {
    }

    public static void main(final String[] args) throws IOException {
        if (args.length < 1) {
            System.err.println("Upotreba: CsvWorkload <putanja-do-csv> [sekundi]");
            System.exit(2);
        }
        final String sadrzaj = Files.readString(Path.of(args[0]), StandardCharsets.UTF_8);
        final long sekundi = args.length > 1 ? Long.parseLong(args[1]) : 30;
        final long kraj = System.nanoTime() + sekundi * 1_000_000_000L;

        System.out.printf("Ulaz: %s (%.1f MB), trajanje: %d s%n",
                args[0], sadrzaj.length() / 1e6, sekundi);

        long krugova = 0;
        final long[] nanos = new long[3];
        final long[] zapisa = new long[3];
        while (System.nanoTime() < kraj) {
            long t = System.nanoTime();
            zapisa[0] += parsiranje(sadrzaj);
            nanos[0] += System.nanoTime() - t;

            t = System.nanoTime();
            zapisa[1] += zaglavlje(sadrzaj);
            nanos[1] += System.nanoTime() - t;

            t = System.nanoTime();
            zapisa[2] += ispis(sadrzaj);
            nanos[2] += System.nanoTime() - t;
            krugova++;
        }

        final String[] imena = {"PARSIRANJE", "ZAGLAVLJE", "ISPIS"};
        System.out.printf("Krugova: %d%n", krugova);
        for (int i = 0; i < 3; i++) {
            System.out.printf("%-11s %6.0f ms ukupno, %8.0f zapisa/s%n", imena[i],
                    nanos[i] / 1e6, zapisa[i] / (nanos[i] / 1e9));
        }
        System.out.println("ponor=" + ponor);
    }

    /** Faza 1: zapis po zapis, svaka kolona po indeksu. */
    static long parsiranje(final String sadrzaj) throws IOException {
        long n = 0;
        try (CSVParser parser = CSVParser.parse(new StringReader(sadrzaj), FORMAT)) {
            for (final CSVRecord zapis : parser) {
                for (int i = 0; i < zapis.size(); i++) {
                    ponor += zapis.get(i).length();
                }
                n++;
            }
        }
        return n;
    }

    /** Faza 2: zaglavlje + pristup po imenu kolone (mapa ime -> indeks). */
    static long zaglavlje(final String sadrzaj) throws IOException {
        long n = 0;
        try (CSVParser parser = CSVParser.parse(new StringReader(sadrzaj), FORMAT_SA_ZAGLAVLJEM)) {
            for (final CSVRecord zapis : parser) {
                ponor += zapis.get("iata_code").length() + zapis.get("name").length()
                        + zapis.get("country_code").length();
                n++;
            }
        }
        return n;
    }

    /** Faza 3: ponovni ispis svih zapisa (navodnici, escape) u Writer koji samo broji. */
    static long ispis(final String sadrzaj) throws IOException {
        long n = 0;
        final BrojacWriter izlaz = new BrojacWriter();
        try (Reader ulaz = new StringReader(sadrzaj);
                CSVParser parser = CSVParser.parse(ulaz, FORMAT);
                CSVPrinter printer = new CSVPrinter(izlaz, CSVFormat.DEFAULT)) {
            for (final CSVRecord zapis : parser) {
                printer.printRecord(zapis);
                n++;
            }
        }
        ponor += izlaz.znakova;
        return n;
    }

    /** Writer koji ne cuva nista, samo broji znakove (izbegava I/O u profilu). */
    private static final class BrojacWriter extends Writer {
        long znakova;

        @Override
        public void write(final char[] buf, final int off, final int len) {
            znakova += len;
        }

        @Override
        public void write(final int c) {
            znakova++;
        }

        @Override
        public void write(final String s, final int off, final int len) {
            znakova += len;
        }

        @Override
        public void flush() {
        }

        @Override
        public void close() {
        }
    }
}
