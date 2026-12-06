export CATALINA_OPTS="-Dsakai.demo=false"

# JDK 21 --add-opens live in tomcat-env.sh. na.sh copies this file to
# apache-tomcat-*/bin/. catalina.sh sources it with /bin/sh, and on
# Debian/Ubuntu that is dash. ${BASH_SOURCE[0]} dies there with
# "Bad substitution", so locate the scripts directory from CATALINA_BASE
# (catalina.sh sets it before the source). The scripts directory is the
# parent of the Tomcat directory.
#
# Skip the append when start-tomcat.sh already put the opens in
# JAVA_OPTS, so the JVM does not get the list twice.
if [ -n "$CATALINA_BASE" ]; then
    _SAKAI_SCRIPTS=$(cd "$(dirname "$CATALINA_BASE")" && pwd)
elif [ -n "$CATALINA_HOME" ]; then
    _SAKAI_SCRIPTS=$(cd "$(dirname "$CATALINA_HOME")" && pwd)
fi
if [ -n "$_SAKAI_SCRIPTS" ] && [ -f "$_SAKAI_SCRIPTS/tomcat-env.sh" ]; then
    TOMCAT_ENV_JDK_ONLY=1
    . "$_SAKAI_SCRIPTS/tomcat-env.sh"
    unset TOMCAT_ENV_JDK_ONLY
    case " $JAVA_OPTS " in
        *" --add-opens=java.base/java.math="*) ;;
        *) JAVA_OPTS="$JAVA_OPTS $JDK21_OPTS" ;;
    esac
fi
