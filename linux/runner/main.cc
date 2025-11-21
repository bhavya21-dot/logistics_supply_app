#include "my_application.h"
#include <flutter_linux/flutter_linux.h>

int main(int argc, char** argv) {
  // Add Google Maps API key as a command line argument
  gchar** new_argv = g_new0(gchar*, argc + 2);
  for (int i = 0; i < argc; i++) {
    new_argv[i] = g_strdup(argv[i]);
  }
  new_argv[argc] = g_strdup("--dart-define=GOOGLE_MAPS_API_KEY=AIzaSyBm0UCc2lVyu4Xn8dXKINn-SjqS5WeX1Rk");
  new_argv[argc + 1] = NULL;
  
  g_autoptr(MyApplication) app = my_application_new();
  return g_application_run(G_APPLICATION(app), argc + 1, new_argv);
}