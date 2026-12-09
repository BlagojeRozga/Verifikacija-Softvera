function Factorial(n: int): int

    ensures 1 <= Factorial(n)
{
    if n == 0 then 1 else Factorial(n-1) * n
}
