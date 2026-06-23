# Makefile — BalekShell
# Usage : make        (compile tout)
#         make clean  (supprime les binaires)

CC      = gcc
CFLAGS  = -Wall -Wextra -o

all: fork_exec thread_exec
	@echo "[Makefile] Compilation terminée."

fork_exec: fork_exec.c
	$(CC) $(CFLAGS) fork_exec fork_exec.c
	@echo "[Makefile] fork_exec compilé."

thread_exec: thread_exec.c
	$(CC) $(CFLAGS) thread_exec thread_exec.c -lpthread
	@echo "[Makefile] thread_exec compilé."

clean:
	rm -f fork_exec thread_exec
	@echo "[Makefile] Binaires supprimés."
