# Lekcija 02: refaktorisanje radi testabilnosti

    java Pre.java     # rezultat zavisi od sata, ispis ide na konzolu -> ne moze da se testira
    java Posle.java   # sat (Clock) i izlaz (PrintWriter) se prosledjuju -> 6 provera uvek prolazi

Tehnike:
1. Izdvoj cistu logiku (`deoDana(int sat)`): ulaz -> izlaz, bez spoljnog sveta.
2. Inverzija zavisnosti: sat, izlaz, mreza, `Random` dolaze kao parametri/interfejsi.
3. U testu ih zamenis laznim (`Clock.fixed`, `StringWriter`, `new Random(42)`).

Commons CSV vec radi ovako: `new Lexer(format, new ExtendedBufferedReader(new StringReader("a,b")))`,
pa testovi nikad ne citaju prave fajlove.
