#!/bin/bash

##################################################
# Running postprocess scripts (external scripts) #
##################################################

# CapturedFiles folder
capt=$1

# ArchivedFiles folder
arch=$2

# Station ID
ID=$3

# Folder for writing logs
LOG_DIR="$HOME/RMS_data/logs/ExScript"


# Host for checking internet connection
HOSTS=(
	"starvisor.ru"
	"ya.ru"
	"dropbox.com"
	"ru000q"
	)

# Internet connection wait time
WAIT_TIME=1800

# Maximum number of attempts
MAX_ATTEMPTS=5


# Folder with scripts location
LOCATION=$(dirname $(readlink --canonicalize $0))"/../.."


print_logo() {
	figlet -ckt "RMS EXTERNAL SCRIPT"
	printf "STARTING EXTERNAL SCRIPT ...\n"
}


rmsExternal() {
        local step=0
        local line=$(printf '%60s' '' | tr ' ' '=')

        print_step() {
                step=$((step + 1))
                printf "\n\n%d. %s\n%s\n" "$step" "$1" "$line"
        }

        printf "\nCurrent captured dir: \n%s\n%s\n" "$capt" "$line"

        print_step "Reboot camera"
        "$LOCATION/ExScripts/Utils/CameraReboot.sh"

#        print_step "Upload CapturedStack to www.starvisor.ru"
#        "$LOCATION/ExScripts/Starvisor/capstack.sh" "$capt" "$ID"

#        print_step "Uploading a timelapse to the Starvisor project server"
#        "$LOCATION/ExScripts/Starvisor/up_timelapse.sh" "$arch"

        print_step "Upload csv-files to cloud storages"
        "$LOCATION/ExScripts/UploadCSV/UploadCSV.sh"

        print_step "Upload archives to FTP-storage"
        "$LOCATION/ExScripts/UpArchives.sh" "$ID"

        print_step "Upload report"
        "$LOCATION/ExScripts/UpSummary.sh" "$arch" "$ID"

        print_step "Cleaning up old logs"
        "$LOCATION/ExScripts/Utils/ClearLogs.sh"
}


check_hosts() {
	# All hosts is reachable
        local all_reachable=0

        for host in "${HOSTS[@]}"; do
                if ping -c 5 -W 2 "$host" &> /dev/null; then
                        echo "Host $host is reachable."
                else
                        echo "Host $host is unreachable."
                        all_reachable=1
                fi
        done

        return $all_reachable
}


ck_internet() {
        for ((attempt=1; attempt<=MAX_ATTEMPTS; attempt++)); do
                echo "Checking internet connection (attempt $attempt/$MAX_ATTEMPTS)..."

                if check_hosts; then
                        echo "Internet connection established!"
                        print_logo
                        rmsExternal
                        return 0
                fi

                # Ждем перед следующей попыткой, только если текущая попытка не была последней
                if [[ $attempt -lt $MAX_ATTEMPTS ]]; then
                        echo "One of the hosts is unreachable! Waiting $WAIT_TIME seconds."
                        sleep "$WAIT_TIME"
                fi
        done

        echo "Error: Failed to establish internet connection after $MAX_ATTEMPTS attempts. Exiting."
        exit 1
}


logger() {
	# Usage: logger [MAIN_FUNC] [LOG_DIR]
	# Get name withort format
	Name=$(basename "$0" | sed 's/\.[^.]*$//')
	# Get current datetime
	now=$(date +%F_%T)
	# Create log folder
	mkdir --parents $2
	# Execute script
	$1 2>&1 | tee $2/$Name.$now.log
}


main() {
	ck_internet
}


logger main $LOG_DIR


exit 0
