#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define KYBER_NAMESPACE(s) PQCLEAN_MLKEM768_CLEAN_##s
#define KYBER_N 256
#define KYBER_Q 3329

void KYBER_NAMESPACE(ntt)(int16_t r[KYBER_N]);
void KYBER_NAMESPACE(invntt)(int16_t r[KYBER_N]);

static int16_t modq(long v) {
    long r = v % KYBER_Q;
    if (r < 0) {
        r += KYBER_Q;
    }
    return (int16_t)r;
}

static int load_input(const char *path, int16_t r[KYBER_N]) {
    FILE *f = fopen(path, "r");
    int i;
    long v;
    if (f == NULL) {
        return -1;
    }
    for (i = 0; i < KYBER_N; i++) {
        if (fscanf(f, "%ld", &v) != 1) {
            fclose(f);
            return -2;
        }
        r[i] = (int16_t)v;
    }
    fclose(f);
    return 0;
}

int main(int argc, char **argv) {
    int16_t r[KYBER_N];
    int i;
    const char *mode;

    if (argc < 2) {
        fprintf(stderr, "usage: %s <ntt|intt> [input.txt]\n", argv[0]);
        return 2;
    }
    mode = argv[1];

    if (argc >= 3) {
        int rc = load_input(argv[2], r);
        if (rc != 0) {
            fprintf(stderr, "failed to read 256 coefficients from %s rc=%d\n", argv[2], rc);
            return 3;
        }
    } else {
        for (i = 0; i < KYBER_N; i++) {
            r[i] = (int16_t)(i + 1);
        }
    }

    if (strcmp(mode, "ntt") == 0) {
        KYBER_NAMESPACE(ntt)(r);
    } else if (strcmp(mode, "intt") == 0) {
        KYBER_NAMESPACE(invntt)(r);
    } else {
        fprintf(stderr, "unknown mode: %s\n", mode);
        return 2;
    }

    for (i = 0; i < KYBER_N; i++) {
        printf("%d\n", (int)modq(r[i]));
    }
    return 0;
}
