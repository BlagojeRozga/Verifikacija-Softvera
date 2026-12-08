# Lekcija 04: testiranje pomoću objekata imitatora (Mockito)

Primer iz materijala: `EmployeeManager` isplaćuje plate preko `BankService`,
a zaposlene čita iz `EmployeeRepository`. Oba su interfejsi -> u testu ih menjamo mock-ovima.

    cd mockito.example
    mvn test          # 35 testova, svi prolaze

## Demonstracija: Mockito hvata dvostruku isplatu

    sed -i 's|bankService.pay(employee.getId(), employee.getSalary());|&\n\t\t\t\tbankService.pay(employee.getId(), employee.getSalary());|' \
        src/main/java/com/example/EmployeeManager.java
    mvn test -Dtest=EmployeeManagerTest     # -> TooManyActualInvocations: Wanted 1 time, But was 2 times
    git checkout src/main/java/com/example/EmployeeManager.java   # vrati original

## Commons CSV (seminarski)
`CSVPrinterTest` koristi `mock(Writer.class)` + `verify(writer, times(1)).close()`
da proveri da `CSVPrinter.close()` zatvara i (ne)flush-uje izlaz.
