#! /bin/bash
if [ "$BASH" = "" ] ;then echo "Please run with bash"; exit 1; fi

source config-dist.sh
if [ "$PORT" == "" ]; then 
    echo "Bad configuration or wrong shell"; 
    exit 
fi

echo 
echo If the server refuses to go down with this script, you might want to use
echo '   ' pgrep java
echo 

if ! command -v lsof >/dev/null 2>&1; then
    echo "lsof is not installed; cannot see who is listening on $PORT"
fi

PROCESS_ID=`lsof -i :$PORT 2>/dev/null | grep -v firefox | grep -v PID | awk '{print $2}'`
if [ "$PROCESS_ID" == "" ]; then
    echo There is no process on $PORT checking for hung tomcat processes
    # ps -a lists processes attached to a terminal. startup.sh leaves
    # Tomcat as PPID 1 with TTY ?, so on Linux that JVM is absent from
    # ps -a, catalina.pid stays, and the next start aborts.
    PROCESS_ID=`ps axww -o pid=,command= 2>/dev/null | grep "[j]ava" | grep "apache-tomcat-$TOMCAT" | awk '{print $1}'`
    if [ "$PROCESS_ID" == "" ] && [ -f apache-tomcat-$TOMCAT/temp/catalina.pid ]; then
        PROCESS_ID=`tr -cd '0-9' < apache-tomcat-$TOMCAT/temp/catalina.pid`
        if [ "$PROCESS_ID" == "" ] || ! kill -0 "$PROCESS_ID" 2>/dev/null; then
            echo "Removing stale catalina.pid"
            rm -f apache-tomcat-$TOMCAT/temp/catalina.pid
            PROCESS_ID=
        else
            echo "Found Tomcat from catalina.pid ($PROCESS_ID), not listening on $PORT"
        fi
    fi
    if [ "$PROCESS_ID" == "" ]; then
        echo Did not find tomcat processes. Checking for any process on $PORT ...
        PROCESS_ID=`lsof -i :$PORT 2>/dev/null | grep -v firefox | grep -v PID | awk '{print $2}'`
        if [ "$PROCESS_ID" == "" ]; then
            echo Did not find any process on $PORT...
            return 2>/dev/null || exit
        else
            echo Found process on $PORT
            lsof -i 4tcp:$PORT -sTCP:LISTEN
            echo Shutting down non-tomcat process on $PROCESS_ID
            kill $PROCESS_ID
        fi
    else
        echo Shutting down process $PROCESS_ID
        ps -ww -p $PROCESS_ID -o user,pid,ppid,tty,time,command 2>/dev/null || true
        # SIGTERM, then SIGKILL. Wait until the PID is gone and drop
        # catalina.pid, otherwise startup.sh still aborts.
        kill $PROCESS_ID 2>/dev/null || true
        sleep 2
        STILL=
        for PID in $PROCESS_ID; do
            if kill -0 $PID 2>/dev/null; then
                echo Killing process $PID
                kill -9 $PID 2>/dev/null || true
                STILL=1
            fi
        done
        if [ -n "$STILL" ]; then
            sleep 1
        fi
        for PID in $PROCESS_ID; do
            if kill -0 $PID 2>/dev/null; then
                echo "Process $PID is still running"
                return 2>/dev/null || exit
            fi
        done
        rm -f apache-tomcat-$TOMCAT/temp/catalina.pid
    fi
    return 2>/dev/null || exit
fi

if [ -f apache-tomcat-$TOMCAT/bin/shutdown.sh ]; then 
    echo "Stopping Tomcat"
    ./apache-tomcat-$TOMCAT/bin/shutdown.sh
fi

# wait 2 seconds and see if we are down
sleep 2
PROCESS_ID=`lsof -i :$PORT | grep -v firefox | grep -v PID | awk '{print $2}'`
if [ "$PROCESS_ID" == "" ]; then
    return 2>/dev/null || exit
else
    echo Stopping process $PROCESS_ID
    lsof -i :$PORT | grep -v firefox | grep -v PID
    kill $PROCESS_ID
    sleep 2
fi

# Try a second time
PROCESS_ID=`lsof -i :$PORT | grep -v firefox | grep -v PID | awk '{print $2}'`
if [ "$PROCESS_ID" == "" ]; then
    return 2>/dev/null || exit
else
    lsof -i :$PORT | grep -v PID
    echo Waiting for process $PROCESS_ID
    sleep 5
    echo Shutting down process $PROCESS_ID
    kill -9 $PROCESS_ID
fi


