package org.apache.commons.csv;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.util.ArrayList;
import java.util.List;

import com.code_intelligence.jazzer.junit.FuzzTest;
import com.code_intelligence.jazzer.mutation.annotation.InRange;
import com.code_intelligence.jazzer.mutation.annotation.NotNull;
import com.code_intelligence.jazzer.mutation.annotation.WithSize;

/**
 * Fuzz testovi za Apache Commons CSV (seminarski rad, Verifikacija softvera).
 *
 * Pokretanje: regresioni rezim  -> mvn test
 *             fuzz rezim        -> JAZZER_FUZZ=1 mvn test -Djazzer.max_duration=60s
 */
class CsvFuzzTest {

    private static final CSVFormat SA_ESCAPE = CSVFormat.DEFAULT.builder().setEscape('\\').get();

    /**
     * Svojstvo 1: parser za BILO KOJI ulaz ili uspe, ili prijavi gresku u ulazu
     * (IOException / CSVException, koju iterator umotava u UncheckedIOException).
     * Svaki drugi izuzetak (NullPointerException, IndexOutOfBounds, ...) je greska u biblioteci.
     */
    @FuzzTest
    void parserNePucaNaProizvoljnomUlazu(@NotNull String ulaz, boolean saEscape) {
        final CSVFormat format = saEscape ? SA_ESCAPE : CSVFormat.DEFAULT;
        try (CSVParser parser = CSVParser.parse(ulaz, format)) {
            for (CSVRecord zapis : parser) {
                zapis.toList();
            }
        } catch (IOException | UncheckedIOException ocekivano) {
            // los CSV ulaz -> dokumentovana greska, to je u redu
        }
    }

    /**
     * Svojstvo 2 (metamorfno, "round-trip"): sta CSVPrinter zapise, CSVParser mora da procita
     * nazad kao iste vrednosti.
     */
    @FuzzTest
    void zapisPaCitanjeDajeIsto(@NotNull @WithSize(min = 1, max = 10) List<@NotNull String> vrednosti,
            boolean saEscape) throws IOException {
        final CSVFormat format = saEscape ? SA_ESCAPE : CSVFormat.DEFAULT;
        final StringBuilder csv = new StringBuilder();
        try (CSVPrinter printer = new CSVPrinter(csv, format)) {
            printer.printRecord(vrednosti);
        }
        final List<List<String>> procitano = new ArrayList<>();
        try (CSVParser parser = CSVParser.parse(csv.toString(), format)) {
            for (CSVRecord zapis : parser) {
                procitano.add(zapis.toList());
            }
        }
        assertEquals(List.of(vrednosti), procitano, () -> "CSV tekst: " + csv.toString().replace("\r", "\\r").replace("\n", "\\n"));
    }

    private static final String[] DELIMITERI = { ",", ";", "\t", "|", "[|]" };

    /**
     * Svojstvo 3: round-trip kada fuzzer bira i FORMAT: delimiter (i visznakovni),
     * da li postoje navodnici i koji je escape znak. Ako nema navodnika, escape je obavezan
     * (inace CSV ne moze da zapise vrednost koja sadrzi delimiter).
     */
    @FuzzTest
    void zapisPaCitanjeSaProizvoljnimFormatom(@NotNull @WithSize(min = 1, max = 6) List<@NotNull String> vrednosti,
            @InRange(min = 0, max = 4) int delimiter, boolean saNavodnicima, boolean escapeUzvicnik) throws IOException {
        final CSVFormat format = CSVFormat.DEFAULT.builder()
                .setDelimiter(DELIMITERI[delimiter])
                .setQuote(saNavodnicima ? Character.valueOf('"') : null)
                .setEscape(escapeUzvicnik ? '!' : '\\')
                .get();
        // NALAZ 1 (vec prijavljen u izvestaju): bez navodnika se zapis [""] upisuje kao prazan red
        // "\r\n", a parser prazne redove preskace -> zapis se gubi. Preskacemo taj slucaj da bi
        // fuzzer mogao da trazi DRUGE greske.
        if (!saNavodnicima && vrednosti.size() == 1 && vrednosti.get(0).isEmpty()) {
            return;
        }
        final StringBuilder csv = new StringBuilder();
        try (CSVPrinter printer = new CSVPrinter(csv, format)) {
            printer.printRecord(vrednosti);
        }
        final List<List<String>> procitano = new ArrayList<>();
        try (CSVParser parser = CSVParser.parse(csv.toString(), format)) {
            for (CSVRecord zapis : parser) {
                procitano.add(zapis.toList());
            }
        }
        assertEquals(List.of(vrednosti), procitano,
                () -> "format: " + format + " | CSV tekst: " + csv.toString().replace("\r", "\\r").replace("\n", "\\n"));
    }
}
