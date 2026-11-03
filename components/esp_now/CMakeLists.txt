# Copy or symlink this directory into AtomVM/src/platforms/esp32/components/hello_esp_now.
idf_component_register(
    SRCS "esp_now_nif.c"
    INCLUDE_DIRS "."
    PRIV_REQUIRES libatomvm avm_sys esp_wifi esp_event esp_netif nvs_flash
    WHOLE_ARCHIVE
)
