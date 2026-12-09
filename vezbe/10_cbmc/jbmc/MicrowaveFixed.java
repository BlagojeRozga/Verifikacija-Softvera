import org.cprover.CProver;

/** Model mikrotalasne rerne iz lekcije 10 + provera svojstva G !(doorOpen && heatOn). */
public class MicrowaveFixed {
    boolean doorOpen = false;
    boolean heatOn = false;

    void openDoor()    { if (!doorOpen && !heatOn) doorOpen = true; }  // ISPRAVKA: vrata ne mogu da se otvore dok grejac radi
    void closeDoor()   { if (doorOpen) doorOpen = false; }
    void turnHeatOn()  { if (!heatOn && !doorOpen) heatOn = true; }
    void turnHeatOff() { if (heatOn) heatOn = false; }

    /** Proizvoljan niz od najvise 5 poziva metoda; posle svakog proveravamo svojstvo. */
    public static void main(String[] args) {
        MicrowaveFixed m = new MicrowaveFixed();
        for (int korak = 0; korak < 5; korak++) {
            int akcija = CProver.nondetInt();
            CProver.assume(akcija >= 0 && akcija < 4);
            switch (akcija) {
                case 0: m.openDoor(); break;
                case 1: m.closeDoor(); break;
                case 2: m.turnHeatOn(); break;
                default: m.turnHeatOff(); break;
            }
            assert !(m.doorOpen && m.heatOn) : "grejac radi dok su vrata otvorena";
        }
    }
}
