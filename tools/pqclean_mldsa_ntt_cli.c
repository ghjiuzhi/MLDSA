#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define DSA_NAMESPACE(s) PQCLEAN_MLDSA44_CLEAN_##s
#define DSA_N 256
#define DSA_Q 8380417

void DSA_NAMESPACE(ntt)(int32_t a[DSA_N]);
void DSA_NAMESPACE(invntt_tomont)(int32_t a[DSA_N]);

static int32_t modq(long long v) {
    long long r = v % DSA_Q;
    if (r < 0) {
        r += DSA_Q;
    }
    return (int32_t)r;
}

static int load_input(const char *path, int32_t a[DSA_N]) {
    FILE *f = fopen(path, "r");
    int i;
    long long v;
    if (f == NULL) {
        return -1;
    }
    for (i = 0; i < DSA_N; i++) {
        if (fscanf(f, "%lld", &v) != 1) {
            fclose(f);
            return -2;
        }
        a[i] = (int32_t)v;
    }
    fclose(f);
    return 0;
}

int main(int argc, char **argv) {
    int32_t a[DSA_N];
    int i;
    const char *mode;

    if (argc < 2) {
        fprintf(stderr, "usage: %s <ntt|intt> [input.txt]\n", argv[0]);
        return 2;
    }
    mode = argv[1];

    if (argc >= 3) {
        int rc = load_input(argv[2], a);
        if (rc != 0) {
            fprintf(stderr, "failed to read 256 coefficients from %s rc=%d\n", argv[2], rc);
            return 3;
        }
    } else {
        for (i = 0; i < DSA_N; i++) {
            a[i] = i + 1;
        }
    }

    if (strcmp(mode, "ntt") == 0) {
        DSA_NAMESPACE(ntt)(a);
    } else if (strcmp(mode, "intt") == 0) {
        DSA_NAMESPACE(invntt_tomont)(a);
    } else {
        fprintf(stderr, "unknown mode: %s\n", mode);
        return 2;
    }

    for (i = 0; i < DSA_N; i++) {
        printf("%d\n", (int)modq(a[i]));
    }
    return 0;
}
