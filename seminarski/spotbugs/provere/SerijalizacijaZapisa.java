import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.ObjectInputStream;
import java.io.ObjectOutputStream;
import java.io.StringReader;

import org.apache.commons.csv.CSVFormat;
import org.apache.commons.csv.CSVParser;
import org.apache.commons.csv.CSVRecord;

/**
 * Provera SpotBugs nalaza SE_TRANSIENT_FIELD_NOT_RESTORED za CSVRecord.parser:
 * sta se desi sa pristupom po imenu kolone posle serijalizacije zapisa?
 */
public class SerijalizacijaZapisa {
    public static void main(String[] args) throws Exception {
        CSVFormat format = CSVFormat.DEFAULT.builder().setHeader().setSkipHeaderRecord(true).get();
        CSVRecord original;
        try (CSVParser p = CSVParser.parse(new StringReader("ime,grad\nAna,Beograd\n"), format)) {
            original = p.getRecords().get(0);
        }
        System.out.println("PRE   get(\"grad\") = " + original.get("grad") + ", toMap() = " + original.toMap()
                + ", getParser() = " + (original.getParser() == null ? "null" : "postoji"));

        ByteArrayOutputStream bajtovi = new ByteArrayOutputStream();
        try (ObjectOutputStream out = new ObjectOutputStream(bajtovi)) {
            out.writeObject(original);
        }
        CSVRecord kopija;
        try (ObjectInputStream in = new ObjectInputStream(new ByteArrayInputStream(bajtovi.toByteArray()))) {
            kopija = (CSVRecord) in.readObject();
        }
        System.out.println("POSLE get(1)      = " + kopija.get(1) + ", toMap() = " + kopija.toMap()
                + ", getParser() = " + (kopija.getParser() == null ? "null" : "postoji")
                + ", isMapped(\"grad\") = " + kopija.isMapped("grad"));
        try {
            System.out.println("POSLE get(\"grad\") = " + kopija.get("grad"));
        } catch (RuntimeException e) {
            System.out.println("POSLE get(\"grad\") -> " + e.getClass().getSimpleName() + ": " + e.getMessage());
        }
    }
}
