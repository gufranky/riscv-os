#include <stdarg.h>
#include "../include/types.h"

extern void uartputc_sync(int c);
static char digits[] = "0123456789abcdef";
void 
uart_putc(int c)
{
    uartputc_sync(c);
}
static void
printint(int fd, long long xx, int base, int sgn)
{
  char buf[20];
  int i, neg;
  unsigned long long x;

  neg = 0;
  if(sgn && xx < 0){
    neg = 1;
    x = -xx;
  } else {
    x = xx;
  }

  i = 0;
  do{
    buf[i++] = digits[x % base];
  }while((x /= base) != 0);
  if(neg)
    buf[i++] = '-';

  while(--i >= 0)
    uart_putc(buf[i]);
}//将数字转化为一个个字符输入
void
print_uart(const char *fmt, ...)
{
    va_list ap;
    va_start(ap, fmt);
    int c0,c1,c2,i,state;
    state = 0;
    for(i=0;fmt[i];i++){
        c0= fmt[i] & 0xff;
        if(state == 0){
            if(c0 == '%'){
                state = '%';
            }
            else
            {
                uart_putc(c0);
            }
        } else if (state == '%')
        {
            c1 = c2 = 0;
            if(c0) c1 = fmt[i+1] & 0xff;
            if(c1) c2 = fmt[i+2] & 0xff;
            if(c0 == 'd')
            {
                printint(0, va_arg(ap, int), 10, 1);//如果上一个是%，则进行匹配，确定是否需要当做变量处理
            }
            else{
                uart_putc('%');
                uart_putc(c0);
            }
            state = 0;
        }
    }
}
