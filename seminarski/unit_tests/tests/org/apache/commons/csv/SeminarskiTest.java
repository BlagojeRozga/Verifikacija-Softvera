package org.apache.commons.csv;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.junit.jupiter.api.Assertions.assertThrows;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.io.StringReader;
import java.util.Arrays;
import java.util.List;

import org.junit.jupiter.api.Disabled;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

/**
 * Novi jedinicni testovi za seminarski rad (Verifikacija softvera, MATF).
 * Klasa je u paketu org.apache.commons.csv da bi mogla da koristi
 * package-private delove (Lexer, CSVFormat.getEscapeChar).
 */
class SeminarskiTest {

    /** Format sa visznakovnim delimiterom "[|]", escape znakom '!' i bez navodnika. */
    private static final CSVFormat VISEZNAKOVNI = CSVFormat.DEFAULT.builder()
            .setDelimiter("[|]")
            .setEscape('!')
            .setQuote(null)
            .get();

    private static final CSVFormat SA_ESCAPE = CSVFormat.DEFAULT.builder().setEscape('\\').get();

    private static List<String> prviRed(final String ulaz, final CSVFormat format) throws IOException {
        try (CSVParser parser = CSVParser.parse(ulaz, format)) {
            return parser.getRecords().get(0).toList();
        }
    }

    // ---------------------------------------------------------------- stampanje

    @Test
    @DisplayName("Stampanje iz Reader-a escape-uje ceo visznakovni delimiter (CSVFormat.java:2391-2392)")
    void stampanjeReaderaEscapeujeViseznakovniDelimiter() throws IOException {
        final StringBuilder izlaz = new StringBuilder();
        // Arrange: vrednost je Reader koji sadrzi delimiter "[|]"
        // Act
        VISEZNAKOVNI.print(new StringReader("a[|]b"), izlaz, true);
        // Assert: svaki znak delimitera dobija escape
        assertEquals("a![!|!]b", izlaz.toString());
    }

    @Test
    @DisplayName("String i Reader daju isti izlaz pri stampanju")
    void stringIReaderDajuIstiIzlaz() throws IOException {
        final StringBuilder izString = new StringBuilder();
        final StringBuilder izReader = new StringBuilder();
        VISEZNAKOVNI.print("x[|]y[|]z", izString, true);
        VISEZNAKOVNI.print(new StringReader("x[|]y[|]z"), izReader, true);
        assertEquals(izString.toString(), izReader.toString());
    }

    // ---------------------------------------------------------------- parsiranje

    @Test
    @DisplayName("Escape-ovan visznakovni delimiter ostaje deo vrednosti")
    void escapeovanDelimiterJeDeoVrednosti() throws IOException {
        assertEquals(Arrays.asList("a[|]b", "c"), prviRed("a![!|!]b[|]c", VISEZNAKOVNI));
    }

    @Test
    @DisplayName("Nepotpun escape delimiter (fali '!' u sredini) nije delimiter (Lexer.java:198)")
    void nepotpunEscapeDelimiterNijeDelimiter() throws IOException {
        // posle '!' dolazi "[x|]": prvi znak delimitera se poklapa, ali izmedju nema escape znaka
        assertEquals(Arrays.asList("a![x|]b", "c"), prviRed("a![x|]b[|]c", VISEZNAKOVNI));
    }

    @Test
    @DisplayName("Zapis -> citanje vraca iste vrednosti (round-trip)")
    void zapisPaCitanjeVracaIsto() throws IOException {
        final List<String> vrednosti = Arrays.asList("a[|]b", "obicno", "kraj!");
        final StringBuilder csv = new StringBuilder();
        try (CSVPrinter printer = new CSVPrinter(csv, VISEZNAKOVNI)) {
            printer.printRecord(vrednosti);
        }
        assertEquals(vrednosti, prviRed(csv.toString(), VISEZNAKOVNI));
    }

    // ---------------------------------------------------------------- readEscape (TODO u Lexer.java:470)

    @ParameterizedTest(name = "\\{0} -> kod {1}")
    @DisplayName("readEscape prevodi poznate escape sekvence")
    @CsvSource({ "r, 13", "n, 10", "t, 9", "b, 8", "f, 12" })
    void readEscapePoznateSekvence(final char posleEscape, final int ocekivaniKod) throws IOException {
        try (Lexer lexer = new Lexer(SA_ESCAPE, new ExtendedBufferedReader(new StringReader(String.valueOf(posleEscape))))) {
            assertEquals(ocekivaniKod, lexer.readEscape());
        }
    }

    @Test
    @DisplayName("readEscape za nepoznat znak vraca EOF (-1)")
    void readEscapeNepoznatZnak() throws IOException {
        try (Lexer lexer = new Lexer(SA_ESCAPE, new ExtendedBufferedReader(new StringReader("a")))) {
            assertEquals(-1, lexer.readEscape());
        }
    }

    @Test
    @DisplayName("readEscape na kraju ulaza baca CSVException")
    void readEscapeNaKrajuUlaza() throws IOException {
        try (Lexer lexer = new Lexer(SA_ESCAPE, new ExtendedBufferedReader(new StringReader("")))) {
            assertThrows(CSVException.class, lexer::readEscape);
        }
    }

    // ---------------------------------------------------------------- podrazumevane vrednosti

    @Test
    @DisplayName("Bez escape znaka getEscapeChar vraca 0 (CSVFormat.java:1837)")
    void bezEscapeZnakaVracaNulu() {
        assertEquals(0, CSVFormat.DEFAULT.getEscapeChar());
    }

    // ---------------------------------------------------------------- dodatne grane

    @Test
    @DisplayName("NALAZ: InputStream se upisuje kao Base64 sa CRLF na kraju (CSVFormat.java:2154-2166)")
    void inputStreamDodajeCrLfNaKraj() throws IOException {
        final CSVFormat bezNavodnika = CSVFormat.DEFAULT.builder().setQuote(null).get();
        final StringBuilder izlaz = new StringBuilder();
        bezNavodnika.print("x", izlaz, true);
        bezNavodnika.print(new ByteArrayInputStream("hi".getBytes("UTF-8")), izlaz, false);
        // "hi" u Base64 je "aGk=", ali Base64OutputStream (commons-codec) dodaje i "\r\n".
        // Ovaj test DOKUMENTUJE trenutno ponasanje verzije 1.14.1.
        assertEquals("x,aGk=\r\n", izlaz.toString());
    }

    @Test
    @Disabled("NALAZ: bez navodnika CRLF iz Base64 vrednosti prelama zapis na dva reda (1.14.1)")
    @DisplayName("Ocekivano: zapis sa InputStream vrednoscu se cita kao jedan red")
    void inputStreamZapisSeCitaKaoJedanRed() throws IOException {
        final CSVFormat bezNavodnika = CSVFormat.DEFAULT.builder().setQuote(null).get();
        final StringBuilder csv = new StringBuilder();
        try (CSVPrinter printer = new CSVPrinter(csv, bezNavodnika)) {
            printer.printRecord("x", new ByteArrayInputStream("hi".getBytes("UTF-8")), "y");
        }
        // Stvarno: dva zapisa, [x, aGk=] i [, y]
        assertEquals(Arrays.asList("x", "aGk=", "y"), prviRed(csv.toString(), bezNavodnika));
    }

    @Test
    @DisplayName("toString formata bez navodnika ne pominje QuoteChar (CSVFormat.java:2542)")
    void toStringBezNavodnika() {
        final String opis = CSVFormat.DEFAULT.builder().setQuote(null).get().toString();
        assertFalse(opis.contains("QuoteChar"), opis);
        assertTrue(CSVFormat.DEFAULT.toString().contains("QuoteChar=<\">"));
    }

    @Test
    @DisplayName("Zadato zaglavlje + skipHeaderRecord nad praznim ulazom ne puca (CSVParser.java:617)")
    void preskakanjeZaglavljaNadPraznimUlazom() throws IOException {
        final CSVFormat format = CSVFormat.DEFAULT.builder().setHeader("A", "B").setSkipHeaderRecord(true).get();
        try (CSVParser parser = CSVParser.parse("", format)) {
            assertTrue(parser.getRecords().isEmpty());
        }
    }
}
