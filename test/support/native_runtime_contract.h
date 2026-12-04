#ifndef LTD_NATIVE_RUNTIME_CONTRACT_H
#define LTD_NATIVE_RUNTIME_CONTRACT_H

#include <dlfcn.h>
#include <stdio.h>
#include <stdlib.h>

static void *require_symbol(void *library, const char *name) {
  dlerror();
  void *symbol = dlsym(library, name);
  const char *error = dlerror();
  if (error != NULL) {
    fprintf(stderr, "%s: %s\n", name, error);
    exit(EXIT_FAILURE);
  }
  return symbol;
}

static int run_native_runtime_contract(int argc, char **argv) {
  if (argc != 2) {
    fprintf(stderr, "Usage: %s LIBTORRENT_BINARY\n", argv[0]);
    return EXIT_FAILURE;
  }
  void *library = dlopen(argv[1], RTLD_NOW | RTLD_LOCAL);
  if (library == NULL) {
    fprintf(stderr, "dlopen: %s\n", dlerror());
    return EXIT_FAILURE;
  }
  typedef int (*version_function)(char *, int);
  typedef void *(*create_function)(void);
  typedef int (*pause_function)(void *);
  typedef void (*close_function)(void *);
  version_function version = (version_function)require_symbol(library, "lt_version");
  create_function create = (create_function)require_symbol(library, "session_create_default");
  pause_function pause_session = (pause_function)require_symbol(library, "session_pause");
  close_function close_session = (close_function)require_symbol(library, "session_close");
  char text[128];
  if (version(text, sizeof(text)) != 0 || text[0] == '\0') {
    fprintf(stderr, "lt_version failed\n");
    return EXIT_FAILURE;
  }
  void *session = create();
  if (session == NULL) {
    fprintf(stderr, "session_create_default failed\n");
    return EXIT_FAILURE;
  }
  int result = pause_session(session);
  close_session(session);
  if (result != 0) {
    fprintf(stderr, "session_pause failed: %d\n", result);
    return EXIT_FAILURE;
  }
  if (dlclose(library) != 0) {
    fprintf(stderr, "dlclose failed: %s\n", dlerror());
    return EXIT_FAILURE;
  }
  printf("PASS: loaded libtorrent %s; created, paused and closed a session\n", text);
  return EXIT_SUCCESS;
}

#endif
