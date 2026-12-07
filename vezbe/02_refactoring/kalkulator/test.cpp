#include "calculator.hpp"
#include <sstream>
#include <cassert>
#include <stdexcept>
int main() {
    std::istringstream in("7 abc 3 4.5 2");      // lazni "korisnik"
    int c; float x, y, r;
    assert(!readChoice(in, &c) && c == 7);       // 7 nije validan izbor
    std::istringstream ops("4.5 2"); readOperands(ops, &x, &y);
    calculate(3, x, y, &r); assert(r == 9.0f);   // 4.5 * 2
    std::ostringstream out; printResults(out, 3, r);
    std::cout << "ispis: [" << out.str() << "]\n";
    try { calculate(9, 1, 1, &r); assert(false); } catch (std::invalid_argument &e) { std::cout << "izuzetak: " << e.what() << "\n"; }
    std::cout << "SVI TESTOVI PROSLI\n";
}
