// Minimal ESP-NOW NIF for AtomVM v0.7 / ESP-IDF 5.x (S3 and C5).
// The Wi-Fi task ONLY copies received data into a FreeRTOS queue.
// All AtomVM term allocation happens synchronously on the calling VM thread.
// Experimental: validate with your exact ESP-IDF/AtomVM checkout on real boards.

#include <string.h>
#include <stdint.h>
#include <stdbool.h>

#include <esp_event.h>
#include <esp_log.h>
#include <esp_netif.h>
#include <esp_now.h>
#include <esp_wifi.h>
#include <nvs_flash.h>
#include <freertos/FreeRTOS.h>
#include <freertos/queue.h>

#include <context.h>
#include <defaultatoms.h>
#include <memory.h>
#include <nifs.h>
#include <portnifloader.h>
#include <term.h>

#define DEMO_MAX_PAYLOAD 250
#define DEMO_QUEUE_DEPTH 16

static const char *TAG = "hello_esp_now";

typedef struct {
    uint8_t sender[6];
    uint16_t length;
    uint8_t payload[DEMO_MAX_PAYLOAD];
} demo_packet_t;

static QueueHandle_t s_receive_queue = NULL;
static bool s_started = false;
static uint8_t s_channel = 0;

// ESP-IDF 5.x callback signature; callback argument buffers are temporary.
static void on_receive(const esp_now_recv_info_t *info, const uint8_t *data, int len)
{
    if (!s_receive_queue || !info || !info->src_addr || !data || len <= 0 || len > DEMO_MAX_PAYLOAD) {
        return;
    }
    demo_packet_t packet = {0};
    memcpy(packet.sender, info->src_addr, 6);
    packet.length = (uint16_t) len;
    memcpy(packet.payload, data, len);
    // Nonblocking; a full queue drops the packet rather than blocking Wi-Fi.
    (void) xQueueSend(s_receive_queue, &packet, 0);
}

static void on_send(const esp_now_send_info_t *info, esp_now_send_status_t status)
{
    if (!info || !info->des_addr) {
        ESP_LOGW(TAG, "send callback without destination, status=%d", (int) status);
        return;
    }

    ESP_LOGI(TAG, "send %02x:%02x:%02x:%02x:%02x:%02x status=%s",
        info->des_addr[0], info->des_addr[1], info->des_addr[2],
        info->des_addr[3], info->des_addr[4], info->des_addr[5],
        status == ESP_NOW_SEND_SUCCESS ? "success" : "fail");
}

static term error_with_code(Context *ctx, int code)
{
    if (memory_ensure_free(ctx, TUPLE_SIZE(2)) != MEMORY_GC_OK) {
        RAISE_ERROR(OUT_OF_MEMORY_ATOM);
    }
    term result = term_alloc_tuple(2, &ctx->heap);
    term_put_tuple_element(result, 0, ERROR_ATOM);
    term_put_tuple_element(result, 1, term_from_int(code));
    return result;
}

static term nif_start(Context *ctx, int argc, term argv[])
{
    (void) argc;
    VALIDATE_VALUE(argv[0], term_is_integer);
    int channel = term_to_int(argv[0]);
    if (channel < 1 || channel > 11) {
        RAISE_ERROR(BADARG_ATOM);
    }
    if (s_started) {
        return (channel == s_channel) ? OK_ATOM : error_with_code(ctx, ESP_ERR_INVALID_STATE);
    }
    if (!s_receive_queue) {
        s_receive_queue = xQueueCreate(DEMO_QUEUE_DEPTH, sizeof(demo_packet_t));
        if (!s_receive_queue) {
            return error_with_code(ctx, ESP_ERR_NO_MEM);
        }
    }

    // AtomVM may already initialize NVS; ESP-IDF reports ESP_OK for repeated init.
    esp_err_t err = nvs_flash_init();
    if (err != ESP_OK) return error_with_code(ctx, err);
    err = esp_netif_init();
    if (err != ESP_OK && err != ESP_ERR_INVALID_STATE) return error_with_code(ctx, err);
    err = esp_event_loop_create_default();
    if (err != ESP_OK && err != ESP_ERR_INVALID_STATE) return error_with_code(ctx, err);

    wifi_init_config_t config = WIFI_INIT_CONFIG_DEFAULT();
    err = esp_wifi_init(&config);
    if (err != ESP_OK) return error_with_code(ctx, err);
    err = esp_wifi_set_storage(WIFI_STORAGE_RAM);
    if (err != ESP_OK) return error_with_code(ctx, err);
    err = esp_wifi_set_mode(WIFI_MODE_STA);
    if (err != ESP_OK) return error_with_code(ctx, err);
    err = esp_wifi_start();
    if (err != ESP_OK) return error_with_code(ctx, err);
    // ESP32-C5はデュアルバンドのため、チャネル固定前に2.4 GHzを明示する。
    err = esp_wifi_set_band_mode(WIFI_BAND_MODE_2G_ONLY);
    if (err != ESP_OK) return error_with_code(ctx, err);
    err = esp_wifi_set_channel((uint8_t) channel, WIFI_SECOND_CHAN_NONE);
    if (err != ESP_OK) return error_with_code(ctx, err);
    uint8_t actual_channel = 0;
    wifi_second_chan_t second_channel = WIFI_SECOND_CHAN_NONE;
    err = esp_wifi_get_channel(&actual_channel, &second_channel);
    if (err != ESP_OK) return error_with_code(ctx, err);
    ESP_LOGI(TAG, "radio band=2.4GHz channel=%u", actual_channel);
    err = esp_now_init();
    if (err != ESP_OK) return error_with_code(ctx, err);
    err = esp_now_register_recv_cb(on_receive);
    if (err != ESP_OK) return error_with_code(ctx, err);
    err = esp_now_register_send_cb(on_send);
    if (err != ESP_OK) return error_with_code(ctx, err);

    s_channel = (uint8_t) channel;
    s_started = true;
    return OK_ATOM;
}

static term nif_add_peer(Context *ctx, int argc, term argv[])
{
    (void) argc;
    VALIDATE_VALUE(argv[0], term_is_binary);
    if (!s_started || term_binary_size(argv[0]) != 6) RAISE_ERROR(BADARG_ATOM);
    esp_now_peer_info_t peer = {0};
    memcpy(peer.peer_addr, term_binary_data(argv[0]), 6);
    peer.channel = s_channel;
    peer.ifidx = WIFI_IF_STA;
    peer.encrypt = false; // PoCでは暗号化しない。
    esp_err_t err = esp_now_add_peer(&peer);
    if (err == ESP_OK || err == ESP_ERR_ESPNOW_EXIST) return OK_ATOM;
    return error_with_code(ctx, err);
}

static term nif_send(Context *ctx, int argc, term argv[])
{
    (void) argc;
    VALIDATE_VALUE(argv[0], term_is_binary);
    VALIDATE_VALUE(argv[1], term_is_binary);
    size_t size = term_binary_size(argv[1]);
    if (!s_started || term_binary_size(argv[0]) != 6 || size == 0 || size > DEMO_MAX_PAYLOAD) {
        RAISE_ERROR(BADARG_ATOM);
    }
    esp_err_t err = esp_now_send((const uint8_t *) term_binary_data(argv[0]),
                                  (const uint8_t *) term_binary_data(argv[1]), size);
    return err == ESP_OK ? OK_ATOM : error_with_code(ctx, err);
}

static term nif_recv(Context *ctx, int argc, term argv[])
{
    (void) argc;
    (void) argv;
    demo_packet_t packet;
    if (!s_receive_queue || xQueueReceive(s_receive_queue, &packet, 0) != pdTRUE) {
        // No available message; polling is always nonblocking.
        return globalcontext_make_atom(ctx->global, ATOM_STR("\x4", "none"));
    }
    size_t needed = TUPLE_SIZE(3) + term_binary_heap_size(6) + term_binary_heap_size(packet.length);
    if (memory_ensure_free(ctx, needed) != MEMORY_GC_OK) {
        RAISE_ERROR(OUT_OF_MEMORY_ATOM);
    }
    term sender = term_from_literal_binary(packet.sender, 6, &ctx->heap, ctx->global);
    term payload = term_from_literal_binary(packet.payload, packet.length, &ctx->heap, ctx->global);
    term result = term_alloc_tuple(3, &ctx->heap);
    term_put_tuple_element(result, 0, OK_ATOM);
    term_put_tuple_element(result, 1, sender);
    term_put_tuple_element(result, 2, payload);
    return result;
}

static term nif_mac(Context *ctx, int argc, term argv[])
{
    (void) argc;
    (void) argv;
    uint8_t mac[6];
    esp_err_t err = esp_wifi_get_mac(WIFI_IF_STA, mac);
    if (err != ESP_OK) return error_with_code(ctx, err);
    if (memory_ensure_free(ctx, TUPLE_SIZE(2) + term_binary_heap_size(6)) != MEMORY_GC_OK) {
        RAISE_ERROR(OUT_OF_MEMORY_ATOM);
    }
    term binary = term_from_literal_binary(mac, 6, &ctx->heap, ctx->global);
    term result = term_alloc_tuple(2, &ctx->heap);
    term_put_tuple_element(result, 0, OK_ATOM);
    term_put_tuple_element(result, 1, binary);
    return result;
}

#define DEMO_NIF(NAME, FN) static const struct Nif NAME = { .base.type = NIFFunctionType, .nif_ptr = FN }
DEMO_NIF(start_nif, nif_start);
DEMO_NIF(add_peer_nif, nif_add_peer);
DEMO_NIF(send_nif, nif_send);
DEMO_NIF(recv_nif, nif_recv);
DEMO_NIF(mac_nif, nif_mac);

static const struct Nif *demo_nif_get(const char *name)
{
    if (strcmp(name, "Elixir.HelloEspNow.Native:start/1") == 0) return &start_nif;
    if (strcmp(name, "Elixir.HelloEspNow.Native:add_peer/1") == 0) return &add_peer_nif;
    if (strcmp(name, "Elixir.HelloEspNow.Native:send/2") == 0) return &send_nif;
    if (strcmp(name, "Elixir.HelloEspNow.Native:recv/0") == 0) return &recv_nif;
    if (strcmp(name, "Elixir.HelloEspNow.Native:mac/0") == 0) return &mac_nif;
    return NULL;
}

REGISTER_NIF_COLLECTION(hello_esp_now, NULL, NULL, demo_nif_get)
