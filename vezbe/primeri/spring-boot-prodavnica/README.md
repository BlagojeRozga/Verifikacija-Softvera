# Spring Boot primer: mala prodavnica (REST API)

Minimalna Spring Boot aplikacija uz čas 3.5 (mreža): server koji sluša na portu 8080
i odgovara na HTTP zahteve u JSON formatu. Sadrži i JUnit testove sa MockMvc.

## Pokretanje (WSL / Linux, treba Java 17+ i Maven)

```bash
mvn test                       # pokreće 3 JUnit testa
mvn package -DskipTests        # pravi target/prodavnica-1.0.jar
java -jar target/prodavnica-1.0.jar
```

U drugom terminalu:

```bash
curl localhost:8080/api/proizvodi
curl -i localhost:8080/api/proizvodi/1
curl -i localhost:8080/api/proizvodi/999
curl -X POST -H 'Content-Type: application/json' -d '{"naziv":"Monitor","cena":25000}' localhost:8080/api/proizvodi
ss -ltnp 'sport = :8080'
```

## Fajlovi

| Fajl | Uloga |
|---|---|
| `pom.xml` | Maven: zavisnosti (Spring Web, Spring Test) i plugin za pokretanje |
| `ProdavnicaApplication.java` | ulazna tačka: podiže ugrađeni Tomcat server |
| `Proizvod.java` | podatak (id, naziv, cena) koji se šalje kao JSON |
| `ProizvodController.java` | "šalteri": GET svi, GET jedan, POST novi |
| `ProizvodControllerTest.java` | testovi: postojeći proizvod, 404, odbijena negativna cena |
