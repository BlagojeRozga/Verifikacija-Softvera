package rs.matf.prodavnica;

// "record" = jednostavna klasa sa poljima; Spring je sam pretvara u JSON.
public record Proizvod(int id, String naziv, double cena) {
}
