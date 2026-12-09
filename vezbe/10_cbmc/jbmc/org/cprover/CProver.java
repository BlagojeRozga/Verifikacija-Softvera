package org.cprover;

/** Minimalni stub API-ja koji JBMC prepoznaje po imenu (nedeterministicke vrednosti i pretpostavke). */
public final class CProver {
    private CProver() { }
    public static int nondetInt() { return 0; }
    public static boolean nondetBoolean() { return false; }
    public static void assume(boolean condition) { if (!condition) throw new RuntimeException("assume"); }
}
