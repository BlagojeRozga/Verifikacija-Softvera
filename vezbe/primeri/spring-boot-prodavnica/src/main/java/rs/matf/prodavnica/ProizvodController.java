package rs.matf.prodavnica;

import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicInteger;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

// Kontroler: svaka metoda je jedan "salter" (URL) na koji klijent salje zahtev.
@RestController
@RequestMapping("/api/proizvodi")
public class ProizvodController {

    private final Map<Integer, Proizvod> baza = new ConcurrentHashMap<>();
    private final AtomicInteger sledeciId = new AtomicInteger(1);

    public ProizvodController() {
        dodaj("Tastatura", 3500);
        dodaj("Mis", 1200);
    }

    private Proizvod dodaj(String naziv, double cena) {
        int id = sledeciId.getAndIncrement();
        Proizvod p = new Proizvod(id, naziv, cena);
        baza.put(id, p);
        return p;
    }

    // GET /api/proizvodi  -> lista svih proizvoda
    @GetMapping
    public List<Proizvod> svi() {
        return baza.values().stream().sorted((a, b) -> a.id() - b.id()).toList();
    }

    // GET /api/proizvodi/1  -> jedan proizvod, ili 404 ako ne postoji
    @GetMapping("/{id}")
    public ResponseEntity<Proizvod> jedan(@PathVariable int id) {
        Proizvod p = baza.get(id);
        return p == null ? ResponseEntity.notFound().build() : ResponseEntity.ok(p);
    }

    // POST /api/proizvodi  sa JSON telom -> dodaje novi proizvod
    @PostMapping
    public ResponseEntity<Proizvod> novi(@RequestBody Proizvod zahtev) {
        if (zahtev.naziv() == null || zahtev.naziv().isBlank() || zahtev.cena() < 0) {
            return ResponseEntity.badRequest().build();
        }
        return ResponseEntity.status(HttpStatus.CREATED).body(dodaj(zahtev.naziv(), zahtev.cena()));
    }
}
