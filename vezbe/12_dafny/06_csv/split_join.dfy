// Pojednostavljeni CSV: linija se deli po separatoru (bez navodnika).
// Dokazujemo svojstvo koje smo Jazzer-om samo TESTIRALI: zapis pa citanje daje isto.

// Deli string po separatoru d. Uvek vraca bar jedno polje ("" -> [""]).
function Split(s: string, d: char): seq<string>
  ensures |Split(s, d)| >= 1
{
  if |s| == 0 then [""]
  else
    var ostatak := Split(s[1..], d);
    if s[0] == d then [""] + ostatak
    else [[s[0]] + ostatak[0]] + ostatak[1..]
}

// Spaja polja separatorom d.
function Join(polja: seq<string>, d: char): string
  requires |polja| >= 1
{
  if |polja| == 1 then polja[0] else polja[0] + [d] + Join(polja[1..], d)
}

// Broj pojavljivanja znaka c u s.
function Broj(s: string, c: char): nat
{
  if |s| == 0 then 0 else (if s[0] == c then 1 else 0) + Broj(s[1..], c)
}

// 1) Round-trip: za SVAKI string s i separator d vazi Join(Split(s)) == s.
lemma JoinSplit(s: string, d: char)
  ensures Join(Split(s, d), d) == s
{
  if |s| > 0 {
    JoinSplit(s[1..], d);            // induktivna hipoteza za kraci string
    var ostatak := Split(s[1..], d);
    if s[0] != d {
      // Join([[s0]+r0] + r[1..]) == [s0] + Join(r)
      if |ostatak| == 1 {
        assert Split(s, d) == [[s[0]] + ostatak[0]];
      } else {
        assert Split(s, d)[1..] == ostatak[1..];
      }
    }
    assert s == [s[0]] + s[1..];
  }
}

// 2) Broj polja = broj separatora + 1.
lemma BrojPolja(s: string, d: char)
  ensures |Split(s, d)| == Broj(s, d) + 1
{
  if |s| > 0 { BrojPolja(s[1..], d); }
}

// 3) Parser koji PRESKACE prazne linije (kao Commons CSV): round-trip NE vazi.
//    Dafny ne moze da dokaze lemu, a konkretan kontraprimer je [""] -> "" -> [].
function ParsirajLinije(linije: seq<string>): seq<string>
{
  if |linije| == 0 then []
  else if linije[0] == "" then ParsirajLinije(linije[1..])
  else [linije[0]] + ParsirajLinije(linije[1..])
}

method Kontraprimer()
{
  var zapisi := [""];                       // jedan zapis sa jednim praznim poljem
  assert ParsirajLinije(zapisi) == [];      // posle citanja: nijedan zapis!
  assert ParsirajLinije(zapisi) != zapisi;  // round-trip je narusen (NALAZ 1 iz Jazzer-a)
}
