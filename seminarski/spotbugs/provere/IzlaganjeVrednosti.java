import java.io.StringReader;

import org.apache.commons.csv.CSVFormat;
import org.apache.commons.csv.CSVParser;
import org.apache.commons.csv.CSVRecord;

/**
 * Provera SpotBugs nalaza EI_EXPOSE_REP za CSVRecord.values():
 * da li izmena vracenog niza menja sam zapis?
 */
public class IzlaganjeVrednosti {
    public static void main(String[] args) throws Exception {
        try (CSVParser p = CSVParser.parse(new StringReader("a,b,c\n"), CSVFormat.DEFAULT)) {
            CSVRecord zapis = p.getRecords().get(0);
            System.out.println("PRE   zapis = " + zapis.toList());
            zapis.values()[0] = "IZMENJENO";
            System.out.println("POSLE zapis = " + zapis.toList() + "  (get(0) = " + zapis.get(0) + ")");
        }
    }
}
