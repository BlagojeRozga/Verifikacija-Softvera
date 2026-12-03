package rs.matf.prodavnica;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

// Ulazna tacka: jedna linija podize veb server, konfiguraciju i sve komponente.
@SpringBootApplication
public class ProdavnicaApplication {
    public static void main(String[] args) {
        SpringApplication.run(ProdavnicaApplication.class, args);
    }
}
