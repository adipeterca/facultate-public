#!/bin/bash

let score=0
let max_score=0
initial_directory=$PWD
homework_clone_dir="<unset>"
small_dir_path="<unset>"
big_dir_path="<unset>"

# For colored output
GREEN="\e[32m"
YELLOW="\e[33m"
RED="\e[31m"
CYAN="\e[36m"
RESET="\e[0m"

function init_eval {

    echo -e "\n\n[ INFO ] Initializez directorul temporar ..."

    homework_clone_dir=$(mktemp -d -p /dev/shm/ homework-XXXX)
    rm -rf $homework_clone_dir
    mkdir -p $homework_clone_dir

    cp -r * $homework_clone_dir/

    cd $homework_clone_dir

    rm ./data/*
    rm ./bin/*
    rm -r ./tmp/*

    echo "Rulez init ..."  ; ./tools/fileops.sh init
    echo "Rulez clean ..." ; ./tools/fileops.sh clean
    echo "Rulez build ..." ; ./tools/fileops.sh build

    if [ ! -f ./bin/fileops_manager ]; then
        echo "[ ERROR ] Nu exista ./bin/fileops_manager dupa ./tools/fileops.sh build"
        echo "          Continutul directorului ./bin/ este:"
        ls -lA ./bin/
        exit 4
    fi

    if [ ! -f ./bin/fileops_worker ]; then
        echo "[ ERROR ] Nu exista ./bin/fileops_worker dupa ./tools/fileops.sh build"
        echo "          Continutul directorului ./bin/ este:"
        ls -lA ./bin/
        exit 5
    fi

    echo "[ INFO ] Inchid orice proces cu numele fileops_worker & fileops_manager"
    pkill fileops_worker
    pkill fileops_manager

    echo "[ INFO ] Initializare completa!"
}

function git_statistics {
    
    echo "[ INFO ] Statistici git:"
    echo "            Ultimul commit: " $(git log -1 --format=%cd)
    echo "            Numarul de commit-uri (fara merges): " $(git rev-list --count --first-parent HEAD)
    echo "            Numarul de commit-uri (cu merges): " $(git rev-list --count HEAD)

}

function create_small_dir {

    echo -e "\n\n[ INFO ] Creez un director cu 100 de foldere cu 10 fisiere fiecare"

    current_dir=$(find /dev/shm/ -type d -name "small*")
    if [[ $current_dir != "" ]] ; then
        if [[ $(find /dev/shm/ -type d -name "small*" | wc -l) -ne 1 ]]; then
            echo "[ EROARE ] Exista mai multe foldere SMALL in /dev/shm. Acestea sunt:"
            ls -l /dev/shm/small*
            exit 1
        else
            small_dir_path=$current_dir
            return
        fi
    fi

    echo "[ INFO ] Un folder precendent nu exista. Creez unul acum ..."

    small_dir_path=$(mktemp -d -p /dev/shm/ small-XXXX)

    for i in {0..100}; do
        if [ $i -eq 0 ]; then
            for j in {1..10}; do
                file_path=$small_dir_path/file$j.txt
                echo "Verificare small dir - nivel $i" > $file_path
            done
        else
            subdir_path=$small_dir_path/dir$i
            mkdir $subdir_path
            for j in {1..10}; do
                file_path=$subdir_path/file$j.txt
                echo "Verificare small dir - nivel $i" > $file_path
            done
        fi
    done
}

function create_big_dir {

    echo -e "\n\n[ INFO ] Creez un director cu 12600 de fisiere si 100 de symlinks"

    current_dir=$(find /dev/shm/ -type d -name "big*")
    if [[ $current_dir != "" ]] ; then
        if [[ $(find /dev/shm/ -type d -name "big*" | wc -l) -ne 1 ]]; then
            echo "[ EROARE ] Exista mai multe foldere big in /dev/shm. Acestea sunt:"
            ls -l /dev/shm/big*
            exit 1
        else
            big_dir_path=$current_dir
            return
        fi
    fi

    echo "[ INFO ] Un folder precendent nu exista. Creez unul acum ..."

    big_dir_path=$(mktemp -p /dev/shm -d big-XXXX)

    for i in {0..100}; do
        if [ $i -eq 0 ]; then
            for j in {1..100}; do
                file_path=$big_dir_path/file$j.txt
                echo "Verificare big dir - nivel $i" > $file_path
            done
        else
            subdir_path=$big_dir_path/dir$i
            mkdir $subdir_path
            for j in {1..100}; do
                file_path=$subdir_path/file$j.txt
                echo "Verificare big dir - nivel $i" > $file_path
            done

            for j in {1..25}; do
                subdir_2_path=$big_dir_path/dir$i/subdir$j
                mkdir $subdir_2_path
                echo "Verificare big dir - nivel $i cu subdir $j" > $subdir_2_path/single_file_$j.txt
            done 
        fi
    done

    for i in {1..50}; do
        ln -s /bin/bash $big_dir_path/bash_symlink_$i
    done

    for i in {51..100}; do
        ln -s /bin/bash $big_dir_path/dir$i/bash_symlink_$i
    done
}

function verificare_sigusr1_1 {

    echo -e "$CYAN \n\n[ INFO ] Verificare 1 SIGUSR1 $RESET"

    create_small_dir
    pkill fileops_manager
    pkill fileops_worker

    file_count=$(find $small_dir_path -mindepth 1 -type f | wc -l)
    echo "[ INFO ] Am creat $file_count fisiere in $small_dir_path"
    echo "         Folderele si symlink-urile nu sunt numarate"

    rm -f data/ipc.mmap
    rm -f data/inventory.db
    rm /tmp/pid_file_sigusr1_1

    echo -e "[ INFO ] Rulez $CYAN ./tools/fileops.sh run -- fileops_manager --root $small_dir_path --workers 5 --simulate-work-ms 200 $RESET" 
    echo -e "         Ruleaza acum, in alt terminal, $YELLOW ./control-script.sh verificare_sigusr1_1 $RESET"
    ./tools/fileops.sh run -- fileops_manager --root $small_dir_path --workers 5 --simulate-work-ms 200 --pid-file /tmp/pid_file_sigusr1_1

    let max_score+=1
    read -p "[ 1 PUNCT ] Punctaj acordat? (y/n) " answer
    if [ $answer = "y" ]; then
        let score+=1
    fi

}

function verificare_sigusr1_2 {

    echo -e "$CYAN \n\n[ INFO ] Verificare 2 SIGUSR1 $RESET"

    create_big_dir
    pkill fileops_manager
    pkill fileops_worker

    file_count=$(find $big_dir_path -mindepth 1 -type f | wc -l)
    echo "[ INFO ] Am creat $file_count fisiere in $big_dir_path"
    echo "         Folderele si symlink-urile nu sunt numarate"

    rm -f data/ipc.mmap
    rm -f data/inventory.db
    rm /tmp/pid_file_sigusr1_2

    echo -e "[ INFO ] Rulez $CYAN ./tools/fileops.sh run -- fileops_manager --root $big_dir_path --workers 7 --pid-file /tmp/pid_file_sigusr1_2 $RESET" 
    echo -e "         Ruleaza acum, in alt terminal, $YELLOW ./control-script.sh verificare_sigusr1_2 $RESET"
    ./tools/fileops.sh run -- fileops_manager --root $big_dir_path --workers 7 --pid-file /tmp/pid_file_sigusr1_2


    let max_score+=1
    read -p "[ 1 PUNCT ] Punctaj acordat? (y/n) " answer
    if [ $answer = "y" ]; then
        let score+=1
    fi

    rm /tmp/output_2_sigusr1
}

function verificare_sigint {

    echo -e "$CYAN \n\n[ INFO ] Verificare SIGINT $RESET"

    create_small_dir
    pkill fileops_manager
    pkill fileops_worker

    file_count=$(find $small_dir_path -mindepth 1 -type f | wc -l)
    echo "[ INFO ] Am creat $file_count fisiere in $small_dir_path"
    echo "         Folderele si symlink-urile nu sunt numarate"

    rm -f data/ipc.mmap
    rm -f data/inventory.db
    rm /tmp/pid_file_sigint

    echo -e "[ INFO ] Rulez $CYAN ./tools/fileops.sh run -- fileops_manager --root $small_dir_path --workers 3 --simulate-work-ms 10000 --graceful-timeout 2 --pid-file /tmp/pid_file_sigint $RESET" 
    echo -e "         Ruleaza acum, in alt terminal, $YELLOW ./control-script.sh verificare_sigint $RESET"
    ./tools/fileops.sh run -- fileops_manager --root $small_dir_path --workers 3 --simulate-work-ms 10000 --graceful-timeout 2 --pid-file /tmp/pid_file_sigint

    let max_score+=1
    read -p "[ 1 PUNCT ] Punctaj acordat? (y/n) " answer
    if [ $answer = "y" ]; then
        let score+=1
    fi
}

function verificare_sigterm {

    echo -e "$CYAN \n\n[ INFO ] Verificare SIGTERM $RESET"

    create_small_dir
    pkill fileops_manager
    pkill fileops_worker

    file_count=$(find $small_dir_path -mindepth 1 -type f | wc -l)
    echo "[ INFO ] Am creat $file_count fisiere in $small_dir_path"
    echo "         Folderele si symlink-urile nu sunt numarate"

    rm -f data/ipc.mmap
    rm -f data/inventory.db
    rm /tmp/pid_file_sigterm

    echo -e "[ INFO ] Rulez $CYAN ./tools/fileops.sh run -- fileops_manager --root $small_dir_path --workers 4 --simulate-work-ms 10000 --graceful-timeout 2 --pid-file /tmp/pid_file_sigterm $RESET" 
    echo -e "         Ruleaza acum, in alt terminal, $YELLOW ./control-script.sh verificare_sigterm $RESET"
    ./tools/fileops.sh run -- fileops_manager --root $small_dir_path --workers 4 --simulate-work-ms 10000 --graceful-timeout 2 --pid-file /tmp/pid_file_sigterm
    

    let max_score+=1
    read -p "[ 1 PUNCT ] Punctaj acordat? (y/n) " answer
    if [ $answer = "y" ]; then
        let score+=1
    fi
}

function verificare_cli_3 {

    trap 'echo "Am primit CTRL+C, intrerup functia si merg mai departe..." ; trap - INT ; return' INT

    echo "[ INFO ] Verificare CLI 3 - 100 de foldere cu 10 fisiere fiecare + VERIFY DATABASE + DUMP DATABASE"

    create_small_dir
    pkill fileops_manager
    pkill fileops_worker

    file_count=$(find $small_dir_path -mindepth 1 -type f | wc -l)
    echo "[ INFO ] Am creat $file_count fisiere in $small_dir_path"
    echo "         Folderele si symlink-urile nu sunt numarate"

    rm -f data/ipc.mmap
    rm -f data/inventory.db

    echo "[ INFO ] Rulez ./tools/fileops.sh run -- fileops_manager --root $small_dir_path --workers 4" 
    echo "[ INFO ] Am inceput la" $(date +"%H:%M:%S")
    ./tools/fileops.sh run -- fileops_manager --root $small_dir_path --workers 4
    echo "[ INFO ] Am terminat de rulat comanda la" $(date +"%H:%M:%S")

    echo "[ INFO ] Acum verificam baza de date. Mai jos gasesti outputul:"
    ./tools/fileops.sh run -- fileops_manager --db data/inventory.db --verify

    cod_terminare=$?

    let max_score+=1
    if [[ $cod_terminare -eq 0 ]]; then
        echo -e "$GREEN Cod de terminare OK $RESET"
        let score+=1
    else
        echo -e "$RED Codul de terminare al comenzii este $cod_terminare - ar terbui sa fie 0. $RESET"
    fi

    echo "[ INFO ] Acum dumpam baza de date"

    let max_score+=1
    if grep -q 1010 <(./tools/fileops.sh run -- fileops_manager --db data/inventory.db --dump) ; then
        echo -e "$GREEN Dump OK $RESET"
        let score+=1
    else
        echo -e "$RED Dump nu a returnat numarul corect de file records. Vezi mai jos outputul complet $RESET"
        ./tools/fileops.sh run -- fileops_manager --db data/inventory.db --dump

        read -p "[ 1 PUNCT ] Punctaj acordat? (y/n) " answer
        if [ $answer = "y" ]; then
            let score+=1
        fi
    fi

    trap - INT
}

function verificare_test_student {

    trap 'echo "Am primit CTRL+C, intrerup functia si merg mai departe..." ; trap - INT ; return' INT

    pkill fileops_manager
    pkill fileops_worker

    if [ ! -f ./tests/t5_signals_pipes.sh ]; then
        echo "[ EROARE ] Nu exista fisierul ./tests/t5_signals_pipes.sh"
        echo "           Directorul curent este $PWD"
        exit 3
    fi

    echo "[ INFO ] Verific testul scris de student - am inceput la" $(date +"%H:%M:%S")

    bash ./tests/t5_signals_pipes.sh

    ls -lA ./reports/ 
    echo "[ INFO ] Am terminat rularea testului scris de student la" $(date +"%H:%M:%S")
    read -p "         Ce raport sa deschid? ./reports/" report_name
    cat ./reports/$report_name 

    read -p "Este totul ok? (y/n)" answer
    if [ $answer = "y" ]; then
        let score+=1
    fi

    trap - INT
}

echo -e "# # # #    ${CYAN}Evaluare T5$RESET    # # # #"
echo -e "Asigura-te ca ma rulezi din directorul temei. Momentan, sunt in directorul $CYAN $PWD $RESET"

read -p "Esti in directorul corect? (y/n) " answer
if [ $answer != "y" ]; then
    echo "Muta-te in directorul corect."
    exit 1
fi

commit_time=$(git log -1 --format=%ct)
target_time=$(date -d "2026-05-25 22:00:00 +0300" +%s)

if (( commit_time > target_time )); then
    echo -e "$RED[ EROARE ] Ultimul commit este DUPA deadline-ul temei T5.$RESET"
    echo "           Ma voi intoarce acum la ultimul commit dinaintea deadline-ului"

    last_commit_hash=$(git rev-list -1 --before="2026-05-11 22:00 +0300" main)
    git checkout $last_commit_hash
fi

init_eval

if [ $# -ne 0 ]; then
    for command in "$@"; do
        "$command"
    done
else
    verificare_cli_3
    verificare_sigusr1_1
    verificare_sigusr1_2

    read -p "Ai implementat SIGINT sau SIGTERM pentru manager? (SIGINT/SIGTERM) " answer
    if [[ $answer = "SIGINT" ]]; then
        verificare_sigint_1
        verificare_sigint_2
    elif [[ $answer = "SIGTERM" ]]; then
        verificare_sigterm_1
        verificare_sigterm_2
    else
        echo -e "$YELLOW Nu am inteles ce ai implementat. Trec peste. $RESET"
    fi

    verificare_test_student
fi

echo -e "$GREEN [ INFO ] Scor total: $score / $max_score $RESET"

cd $initial_directory
rm -r $homework_clone_dir
git_statistics