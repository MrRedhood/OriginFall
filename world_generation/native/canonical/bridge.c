/* Godot 4.8 public GDExtension C interface. Exclusive canonical native-world session. */
#include "gdextension_interface.h"
#include "session.h"
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#define APIS(X) \
 X(StringNameNewWithLatin1Chars,string_name_new_with_latin1_chars) \
 X(StringNewWithUtf8Chars,string_new_with_utf8_chars) \
 X(StringToUtf8Chars,string_to_utf8_chars) \
 X(ClassdbConstructObject2,classdb_construct_object2) \
 X(ClassdbRegisterExtensionClass4,classdb_register_extension_class4) \
 X(ClassdbRegisterExtensionClassMethod,classdb_register_extension_class_method) \
 X(ClassdbUnregisterExtensionClass,classdb_unregister_extension_class) \
 X(ClassdbGetMethodBind,classdb_get_method_bind) \
 X(ObjectMethodBindPtrcall,object_method_bind_ptrcall) \
 X(ObjectSetInstance,object_set_instance) \
 X(VariantGetPtrDestructor,variant_get_ptr_destructor) \
 X(VariantGetType,variant_get_type) \
 X(VariantDestroy,variant_destroy) \
 X(GetVariantFromTypeConstructor,get_variant_from_type_constructor) \
 X(GetVariantToTypeConstructor,get_variant_to_type_constructor)
#define DECL(T,n) static GDExtensionInterface##T n;
APIS(DECL)
static GDExtensionClassLibraryPtr lib;
static void *klass,*parent,*method,*method_local,*empty,*hint,*object_name,*notify_name;
static GDExtensionMethodBindPtr notification;
static GDExtensionObjectPtr create(void *unused,GDExtensionBool notify){
    (void)unused;
    GDExtensionObjectPtr obj=classdb_construct_object2(&parent);
    if(!obj)return NULL;
    object_set_instance(obj,&klass,canonical_session_create());
    if(notify && notification){
        int64_t what=0;
        GDExtensionBool reversed=0;
        GDExtensionConstTypePtr args[]={&what,&reversed};
        object_method_bind_ptrcall(notification,obj,args,NULL);
    }
    return obj;
}
static void release(void *unused,GDExtensionClassInstancePtr s){
    (void)unused;
    canonical_session_close(s);
}
static void invoke(void *unused,GDExtensionClassInstancePtr s,const GDExtensionConstVariantPtr *args,GDExtensionInt argc,GDExtensionVariantPtr ret,GDExtensionCallError *error){
    int local=unused!=NULL;
    if(argc!=1 || variant_get_type(args[0])!=GDEXTENSION_VARIANT_TYPE_STRING){
        error->error=GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
        error->argument=0;error->expected=GDEXTENSION_VARIANT_TYPE_STRING;return;
    }
    void *input=NULL,*result=NULL;
    get_variant_to_type_constructor(GDEXTENSION_VARIANT_TYPE_STRING)(&input,(GDExtensionVariantPtr)args[0]);
    int64_t length=string_to_utf8_chars(&input,NULL,0);
    int64_t cap=local?(256LL*1024LL+72LL):4096LL;
    char *buf=length>0 && length<=cap?malloc((size_t)length):NULL;
    char *response=NULL;
    if(buf){
        string_to_utf8_chars(&input,buf,length);
        response=local?canonical_session_request_local(s,buf,(size_t)length):canonical_session_request(s,buf,(size_t)length);
        free(buf);
    }
    variant_get_ptr_destructor(GDEXTENSION_VARIANT_TYPE_STRING)(&input);
    string_new_with_utf8_chars(&result,response?response:"{\"ok\":false}");
    if(response)canonical_response_free(response);
    variant_destroy(ret);
    get_variant_from_type_constructor(GDEXTENSION_VARIANT_TYPE_STRING)(ret,&result);
    variant_get_ptr_destructor(GDEXTENSION_VARIANT_TYPE_STRING)(&result);
    error->error=GDEXTENSION_CALL_OK;
}
static void initialize(void *u,GDExtensionInitializationLevel level){
    (void)u;
    if(level!=GDEXTENSION_INITIALIZATION_SCENE)return;
    string_name_new_with_latin1_chars(&klass,"OriginAICanonicalWorld",0);
    string_name_new_with_latin1_chars(&parent,"RefCounted",0);
    string_name_new_with_latin1_chars(&method,"request",0);
    string_name_new_with_latin1_chars(&method_local,"request_local",0);
    string_name_new_with_latin1_chars(&empty,"",0);
    string_name_new_with_latin1_chars(&object_name,"Object",0);
    string_name_new_with_latin1_chars(&notify_name,"notification",0);
    string_new_with_utf8_chars(&hint,"");
    notification=classdb_get_method_bind(&object_name,&notify_name,4023243586LL);
    GDExtensionClassCreationInfo4 info={0};
    info.is_exposed=1;
    info.create_instance_func=create;
    info.free_instance_func=release;
    classdb_register_extension_class4(lib,&klass,&parent,&info);
    GDExtensionPropertyInfo result={GDEXTENSION_VARIANT_TYPE_STRING,&empty,&empty,0,&hint,6};
    GDExtensionClassMethodInfo m={0};
    m.name=&method;m.call_func=invoke;m.method_flags=GDEXTENSION_METHOD_FLAG_NORMAL|GDEXTENSION_METHOD_FLAG_VARARG;
    m.has_return_value=1;m.return_value_info=&result;
    classdb_register_extension_class_method(lib,&klass,&m);
    m.name=&method_local;m.method_userdata=&method_local;
    classdb_register_extension_class_method(lib,&klass,&m);
}
static void terminate(void *u,GDExtensionInitializationLevel level){
    (void)u;
    if(level!=GDEXTENSION_INITIALIZATION_SCENE)return;
    classdb_unregister_extension_class(lib,&klass);
    void **names[]={&klass,&parent,&method,&method_local,&empty,&object_name,&notify_name};
    for(unsigned i=0;i<7;i++)variant_get_ptr_destructor(GDEXTENSION_VARIANT_TYPE_STRING_NAME)(names[i]);
    variant_get_ptr_destructor(GDEXTENSION_VARIANT_TYPE_STRING)(&hint);
}
GDExtensionBool originai_canonical_init(GDExtensionInterfaceGetProcAddress get,GDExtensionClassLibraryPtr library,GDExtensionInitialization *init){
#define GET(T,n) n=(GDExtensionInterface##T)(void (*)(void))get(#n); if(!n)return 0;
    APIS(GET)
    lib=library;
    init->initialize=initialize;
    init->deinitialize=terminate;
    init->minimum_initialization_level=GDEXTENSION_INITIALIZATION_SCENE;
    init->userdata=NULL;
    return 1;
}

