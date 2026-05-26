#!/bin/bash

# For colored output
GREEN="\e[32m"
YELLOW="\e[33m"
RED="\e[31m"
CYAN="\e[36m"
RESET="\e[0m"

function verificare_sigusr1_1 {

    fileops_manager_pid=$(cat /tmp/pid_file_sigusr1_1)
    echo -e "[ INFO ] $CYAN fileops_manager $RESET are PID $fileops_manager_pid"

    for i in {1..3}; do
        
        echo "[ INFO ] Astept 5 secunde - iteratia $i / 3 ..."
        sleep 5

        echo -e "[ INFO ] Trimit $CYAN SIGUSR1 $RESET catre $fileops_manager_pid"
        kill -SIGUSR1 $fileops_manager_pid
    done
}

function verificare_sigusr1_2 {

    # Folosita pentru directorul BIG, unde update-urile ar trebui sa fie in timp real

    fileops_manager_pid=$(cat /tmp/pid_file_sigusr1_2)
    echo -e "[ INFO ] $CYAN fileops_manager $RESET are PID $fileops_manager_pid"

    for i in {1..3}; do
        
        echo "[ INFO ] Astept 1 secunda - iteratia $i / 3 ..."
        sleep 1

        echo -e "[ INFO ] Trimit $CYAN SIGUSR1 $RESET catre $fileops_manager_pid"
        kill -SIGUSR1 $fileops_manager_pid
    done
}

function verificare_sigint {

    fileops_manager_pid=$(cat /tmp/pid_file_sigint)

    echo "[ INFO ] Mai jos sunt PID-urile pentru workerii creati - sunt 3 la numar"
    pgrep -a fileops_worker

    echo -e "[ INFO ] Astept 5 secunde, dupa trimit $CYAN SIGINT $RESET catre $fileops_manager_pid..."
    sleep 5

    kill -SIGINT $fileops_manager_pid

    echo "[ INFO ] Acum astept inchiderea procesului fileops_manager cu PID $fileops_manager_pid ... " 
    echo "         fileops_manager ar trebui sa se inchida dupa ce se inchid copiii lui (3 la numar, cu un graceful-timeout de 2 secunde)"
    echo "         Am inceput la" $(date +"%H:%M:%S")

    # Hackish way sa astept un proces care NU este copil al Bash-ului curent
    while kill -0 "$fileops_manager_pid" 2>/dev/null; do
        sleep 1
    done

    echo "[ INFO ] Procesul s-a terminat."
}

function verificare_sigterm {

    fileops_manager_pid=$(cat /tmp/pid_file_sigterm)

    echo "[ INFO ] Mai jos sunt PID-urile pentru workerii creati - sunt 4 la numar"
    pgrep -a fileops_worker

    echo -e "[ INFO ] Astept 5 secunde, dupa trimit $CYAN SIGTERM $RESET catre $fileops_manager_pid..."
    sleep 5

    kill -SIGTERM $fileops_manager_pid

    echo "[ INFO ] Acum astept inchiderea procesului fileops_manager cu PID $fileops_manager_pid ... " 
    echo "         fileops_manager ar trebui sa se inchida dupa ce se inchid copiii lui (3 la numar, cu un graceful-timeout de 2 secunde)"
    echo "         Am inceput la" $(date +"%H:%M:%S")

    # Hackish way sa astept un proces care NU este copil al Bash-ului curent
    while kill -0 "$fileops_manager_pid" 2>/dev/null; do
        sleep 1
    done

    echo "[ INFO ] Procesul s-a terminat."
}

if [[ $# -eq 1 ]]; then
    "$1"
else
    echo -e "$YELLOW Usage: ./control-script.sh <function_name>"
    exit 1
fi