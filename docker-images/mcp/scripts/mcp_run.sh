#!/usr/bin/env bash
set -e
set +x

# expand gc options based upon java version
function get_gc_opts {
  if [ "${STRIMZI_GC_LOG_ENABLED}" == "true" ]; then
    echo "-Xlog:gc*:stdout:time -XX:NativeMemoryTracking=summary"
  else
    # no gc options
    echo ""
  fi
}

export MALLOC_ARENA_MAX=2

# Use the JBoss LogManager for java.util.logging (required by Quarkus); user JAVA_OPTS are appended to it
JAVA_OPTS="-Djava.util.logging.manager=org.jboss.logmanager.LogManager ${JAVA_OPTS}"

# Make sure that we use /dev/urandom
JAVA_OPTS="${JAVA_OPTS} -Djava.security.egd=file:/dev/./urandom"

# Enable GC logging for memory tracking
JAVA_OPTS="${JAVA_OPTS} $(get_gc_opts)"

# Exit when we run out of heap memory
JAVA_OPTS="${JAVA_OPTS} -XX:+ExitOnOutOfMemoryError"

# Default memory options used when the user didn't configure any of these options.
# Higher than the operator's 15/20 on purpose: the MCP server's memory is mostly heap (container limit 768Mi).
if [[ "${JAVA_OPTS} ${JAVA_OPTS_APPEND}" != *"MinRAMPercentage"* && "${JAVA_OPTS} ${JAVA_OPTS_APPEND}" != *"MaxRAMPercentage"* ]]; then
  JAVA_OPTS="${JAVA_OPTS} -XX:MaxRAMPercentage=75"
fi

# Disable FIPS if needed
if [ "$FIPS_MODE" = "disabled" ]; then
    JAVA_OPTS="${JAVA_OPTS} -Dredhat.crypto-policies=false"
fi

set -x

# JAVA_OPTS and JAVA_OPTS_APPEND are unquoted on purpose so they are split into separate arguments
# shellcheck disable=SC2086
exec /usr/bin/tini -w -e 143 -- java ${JAVA_OPTS} ${JAVA_OPTS_APPEND} -jar "${STRIMZI_HOME}/quarkus-app/quarkus-run.jar" "$@"
