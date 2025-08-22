extern int main(int argc, char** argvs)__attribute__((section(".appimg")));
//#define TESTADDR      (*(volatile unsigned long *)0xC0000000)
extern volatile unsigned long * test;
volatile unsigned long * test = (volatile unsigned long *)0xC4000000;
int main(int argc, char** argvs) {
    *test = 2;
	return *test;
}

