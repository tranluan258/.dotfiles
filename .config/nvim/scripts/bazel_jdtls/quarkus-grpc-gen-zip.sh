#!/bin/bash
set -e
# Variant of a protoc + grpc-java + quarkus-mutiny generator script that writes each generator to its own zip,
# so files differing only by case (FooService vs FOOService) survive on macOS disks.


# ===============================
# Quarkus gRPC (Mutiny) Generator
# ===============================
# Called by Bazel genrule. Tools are pre-resolved by Bazel for hermeticity.

PROTO_INCLUDE_DIR=$1
DEP_PROTO_DIR=$2
OUTPUT_DIR=$3
JAVA_CMD=$(realpath "$4")

ABS_PROTOC=$(realpath "$5")
ABS_GRPC_JAVA_PLUGIN=$(realpath "$6")
ABS_QUARKUS_PLUGIN_JAR=$(realpath "$7")
ABS_JPROTOC_JAR=$(realpath "$8")
ABS_PROTOBUF_JAVA_JAR=$(realpath "$9")
ABS_GRPC_CORE_JAR=$(realpath "${10}")
shift 10
PROTO_FILES=("$@")

mkdir -p "$OUTPUT_DIR"

TEMP_DIR=$(mktemp -d)
SHIM="$TEMP_DIR/protoc-gen-grpc-java-mutiny.sh"

cat > "$SHIM" <<EOF
#!/bin/bash
exec "$JAVA_CMD" -cp "$ABS_QUARKUS_PLUGIN_JAR:$ABS_JPROTOC_JAR:$ABS_PROTOBUF_JAVA_JAR:$ABS_GRPC_CORE_JAR" io.quarkus.grpc.protoc.plugin.MutinyGrpcGenerator "\$@"
EOF
chmod +x "$SHIM"

if [ ${#PROTO_FILES[@]} -eq 0 ]; then
  echo "ERROR: No proto files provided"
  rm -rf "$TEMP_DIR"
  exit 1
fi

"$ABS_PROTOC" \
  -I"$PROTO_INCLUDE_DIR" \
  -I"$DEP_PROTO_DIR" \
  --plugin=protoc-gen-grpc-java="$ABS_GRPC_JAVA_PLUGIN" \
  --plugin=protoc-gen-grpc-java-mutiny="$SHIM" \
  --java_out="$OUTPUT_DIR/java.zip" \
  --grpc-java_out="$OUTPUT_DIR/grpc.zip" \
  --grpc-java-mutiny_out="$OUTPUT_DIR/mutiny.zip" \
  "${PROTO_FILES[@]}"

if [ "$(find "$OUTPUT_DIR" -name "*.zip" -type f | wc -l)" -eq 0 ]; then
  echo "ERROR: No source zips were generated!"
  rm -rf "$TEMP_DIR"
  exit 1
fi

rm -rf "$TEMP_DIR"
