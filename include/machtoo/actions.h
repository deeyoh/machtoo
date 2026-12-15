#ifndef MACHTOO_ACTIONS_H
#define MACHTOO_ACTIONS_H

#include <stdbool.h>
#include "app.h"

/* Mirrors the `Action.Handler` struct interface. */
typedef struct {
  const void *handler_ptr;

  void (*hide_main_window)(const void *context);
  void (*focus_list)(const void *context);
} MachtooActionCallbacks;

bool machtoo_app_set_action_callbacks(
    MachtooApp *app,
    MachtooActionCallbacks callbacks
);

void machtoo_app_clear_action_callbacks(MachtooApp *app);

#endif
