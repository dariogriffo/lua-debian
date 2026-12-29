lua_VERSION=$1
BUILD_VERSION=$2
ARCH=${3:-amd64}  # Default to amd64 if no architecture specified

./build_src.sh $1 $2
./build_debian.sh $1 $2 $3
