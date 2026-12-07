# -g: simboli za debager; -fno-stack-protector: namerno iskljucena zastita steka
sample: main.c
	gcc -g -fno-stack-protector $^ -o $@

release: main.c
	gcc -O2 -fno-stack-protector $^ -o sample_release

clean:
	rm -f sample sample_release
