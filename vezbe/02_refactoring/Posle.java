import java.io.PrintWriter;
import java.io.StringWriter;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalTime;
import java.time.ZoneOffset;

// POSLE refaktorisanja: zavisnosti (sat i izlaz) se PROSLEDJUJU spolja.
// U produkciji prosledimo pravi sat i System.out, u testu lazni sat i StringWriter.
public class Posle {
    // 1) cista logika: ulaz -> izlaz, bez sata i konzole
    static String deoDana(int sat) {
        return sat < 12 ? "Dobro jutro" : sat < 18 ? "Dobar dan" : "Dobro vece";
    }

    // 2) zavisnosti kao parametri (inverzija zavisnosti)
    static void pozdravi(String ime, Clock sat, PrintWriter izlaz) {
        int h = LocalTime.now(sat).getHour();
        izlaz.println(deoDana(h) + ", " + ime + "!");
        izlaz.flush();
    }

    static Clock satU(int h) {   // "zamrznuti" sat za testove
        return Clock.fixed(Instant.parse(String.format("2026-12-07T%02d:00:00Z", h)), ZoneOffset.UTC);
    }

    static void proveri(String opis, String dobijeno, String ocekivano) {
        System.out.println((dobijeno.equals(ocekivano) ? "PROSAO " : "PAO    ") + opis
                + "  -> \"" + dobijeno.strip() + "\"");
    }

    public static void main(String[] args) {
        // produkcija: pravi sat i prava konzola
        pozdravi("Blagoje", Clock.systemDefaultZone(), new PrintWriter(System.out));

        // "testovi": isti kod, lazne zavisnosti, rezultat uvek isti
        int[] sati = {9, 11, 12, 17, 18, 23};
        String[] ocek = {"Dobro jutro", "Dobro jutro", "Dobar dan", "Dobar dan", "Dobro vece", "Dobro vece"};
        for (int i = 0; i < sati.length; i++) {
            StringWriter buf = new StringWriter();
            pozdravi("Ana", satU(sati[i]), new PrintWriter(buf));
            proveri(sati[i] + "h", buf.toString(), ocek[i] + ", Ana!" + System.lineSeparator());
        }
    }
}
