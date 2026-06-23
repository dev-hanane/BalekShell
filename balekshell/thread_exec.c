/*
 * thread_exec.c — Exécution d'une commande via pthread
 * Compilation : gcc thread_exec.c -o thread_exec -lpthread
 * Usage       : ./thread_exec "commande"
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <pthread.h>
#include <time.h>

/* Structure passée au thread */
typedef struct {
    char cmd[4096];   /* la commande à exécuter */
    int  exit_code;   /* code de retour rempli par le thread */
} ThreadArgs;

/* Affiche le temps écoulé en ms */
long elapsed_ms(struct timespec start, struct timespec end) {
    return (end.tv_sec - start.tv_sec) * 1000
         + (end.tv_nsec - start.tv_nsec) / 1000000;
}

/* ── Fonction exécutée par le thread ── */
void *thread_run(void *arg) {
    ThreadArgs *args = (ThreadArgs *)arg;

    printf("[thread_exec] Thread démarré (TID : %lu)\n",
           (unsigned long)pthread_self());
    printf("[thread_exec] Commande        : %s\n", args->cmd);
    printf("─────────────────────────────────────\n");

    /* Exécute la commande */
    int ret = system(args->cmd);

    printf("─────────────────────────────────────\n");

    args->exit_code = (ret == 0) ? 0 : 1;

    if (ret == 0)
        printf("[thread_exec] Thread : succès (code 0)\n");
    else
        printf("[thread_exec] Thread : erreur (code %d)\n", ret);

    return NULL;
}

int main(int argc, char *argv[]) {

    if (argc < 2) {
        fprintf(stderr, "[thread_exec] ERREUR : aucune commande fournie\n");
        fprintf(stderr, "Usage : ./thread_exec \"commande\"\n");
        return 101;
    }

    /* Reconstitue la commande complète */
    ThreadArgs args;
    memset(&args, 0, sizeof(args));
    for (int i = 1; i < argc; i++) {
        strncat(args.cmd, argv[i], sizeof(args.cmd) - strlen(args.cmd) - 1);
        if (i < argc - 1)
            strncat(args.cmd, " ", sizeof(args.cmd) - strlen(args.cmd) - 1);
    }
    args.exit_code = 0;

    printf("[thread_exec] PID processus   : %d\n", getpid());
    printf("[thread_exec] Création du thread...\n");

    struct timespec t_start, t_end;
    clock_gettime(CLOCK_MONOTONIC, &t_start);

    /* ── Création du thread ── */
    pthread_t tid;
    int rc = pthread_create(&tid, NULL, thread_run, &args);

    if (rc != 0) {
        fprintf(stderr, "[thread_exec] ERREUR pthread_create : %d\n", rc);
        return 1;
    }

    printf("[thread_exec] Thread créé (TID : %lu) — attente...\n",
           (unsigned long)tid);

    /* ── Attente de la fin du thread ── */
    pthread_join(tid, NULL);

    clock_gettime(CLOCK_MONOTONIC, &t_end);
    long ms = elapsed_ms(t_start, t_end);

    printf("[thread_exec] Thread terminé  : code = %d\n", args.exit_code);
    printf("[thread_exec] Durée totale    : %ld ms\n", ms);

    return args.exit_code;
}
