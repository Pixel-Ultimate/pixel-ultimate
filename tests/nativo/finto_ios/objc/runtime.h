// Finto runtime Objective-C, il minimo per compilare ciclo_ios.cpp fuori da un Mac (tests/nativo/prova_ciclo_ios.cpp). Le firme sono quelle di Apple.
#pragma once
typedef struct objc_class *Class;
typedef struct objc_object *id;
typedef struct objc_selector *SEL;
typedef struct objc_method *Method;
typedef bool BOOL;
#define YES true
#define NO false
extern "C" {
typedef void (*IMP)(void);
id objc_getClass(const char *nome);
SEL sel_registerName(const char *nome);
BOOL sel_isEqual(SEL a, SEL b);
Method class_getInstanceMethod(Class classe, SEL nome);
IMP method_setImplementation(Method metodo, IMP nuovo);
}
