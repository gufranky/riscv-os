#include "../../include/types.h"
#include "../../include/print.h"
extern void uartinit(void);

void
main()
{
    uartinit();
    print_uart("xv6 kernel is booting\n");
    print_uart("hello,OS");
    while(1);
}