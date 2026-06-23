/*
 * fork_exec.c — Exécution d'une commande via fork()
 * Compilation : gcc fork_exec.c -o fork_exec
 * Usage       : ./fork_exec "commande"
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <time.h>

/* Affiche le temps écoulé en ms */
long elapsed_ms(struct timespec start, struct timespec end) {
    return (end.tv_sec - start.tv_sec) * 1000
         + (end.tv_nsec - start.tv_nsec) / 1000000;
}

int main(int argc, char *argv[]) {

    if (argc < 2) {
        fprintf(stderr, "[fork_exec] ERREUR : aucune commande fournie\n");
        fprintf(stderr, "Usage : ./fork_exec \"commande\"\n");
        return 101;
    }

    /* Reconstitue la commande complète depuis les arguments */
    char cmd[4096] = {0};
    for (int i = 1; i < argc; i++) {
        strncat(cmd, argv[i], sizeof(cmd) - strlen(cmd) - 1);
        if (i < argc - 1)
            strncat(cmd, " ", sizeof(cmd) - strlen(cmd) - 1);
    }

    printf("[fork_exec] Commande reçue  : %s\n", cmd);
    printf("[fork_exec] PID parent      : %d\n", getpid());

    struct timespec t_start, t_end;
    clock_gettime(CLOCK_MONOTONIC, &t_start);

    /* ── Création du processus fils ── */
    pid_t pid = fork();

    if (pid < 0) {
        /* fork() a échoué */
        perror("[fork_exec] ERREUR fork");
        return 1;

    } else if (pid == 0) {
        /* ── CODE DU FILS ── */
        printf("[fork_exec] PID fils        : %d\n", getpid());
        printf("[fork_exec] PID parent (vu du fils) : %d\n", getppid());
        printf("[fork_exec] Exécution en cours...\n");
        printf("─────────────────────────────────────\n");

        /* Exécute la commande via /bin/sh */
        int ret = system(cmd);

        printf("─────────────────────────────────────\n");
        if (ret == 0)
            printf("[fork_exec] Fils : succès (code 0)\n");
        else
            printf("[fork_exec] Fils : erreur (code %d)\n", ret);

        exit(ret == 0 ? 0 : 1);

    } else {
        /* ── CODE DU PARENT ── */
        printf("[fork_exec] Fils créé (PID : %d) — parent en attente...\n", pid);

        int status;
        waitpid(pid, &status, 0);   /* attend la fin du fils */

        clock_gettime(CLOCK_MONOTONIC, &t_end);
        long ms = elapsed_ms(t_start, t_end);

        if (WIFEXITED(status)) {
            int code = WEXITSTATUS(status);
            printf("[fork_exec] Fils terminé    : code de sortie = %d\n", code);
            printf("[fork_exec] Durée totale    : %ld ms\n", ms);
            return code;
        } else {
            printf("[fork_exec] Fils tué par un signal\n");
            return 1;
        }
    }
}
