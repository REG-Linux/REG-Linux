# Device model as resolved by S001populate (e.g. Anbernic_RG_DS)
if [ -r /run/board-model ]; then
    export REG_BOARD_MODEL="$(cat /run/board-model)"
fi
