import java.time.LocalTime;

// PRE refaktorisanja: funkcija sama uzima vreme i sama pise na ekran.
// Ne moze da se testira: rezultat zavisi od trenutnog sata, a izlaz ode na konzolu.
public class Pre {
    static void pozdravi(String ime) {
        int sat = LocalTime.now().getHour();          // skrivena zavisnost #1: sat
        String deo = sat < 12 ? "Dobro jutro" : sat < 18 ? "Dobar dan" : "Dobro vece";
        System.out.println(deo + ", " + ime + "!");   // skrivena zavisnost #2: konzola
    }

    public static void main(String[] args) {
        pozdravi("Blagoje");
    }
}
