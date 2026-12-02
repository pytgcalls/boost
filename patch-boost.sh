function patch_boost() {
  git -C libs/process checkout -- src/posix/close_handles.cpp
  git -C libs/process apply <<'EOF'
diff --git a/src/posix/close_handles.cpp b/src/posix/close_handles.cpp
index 5795a3b..bf510da 100644
--- a/src/posix/close_handles.cpp
+++ b/src/posix/close_handles.cpp
@@ -178,10 +178,15 @@ void close_all(const std::vector<int> & whitelist, error_code & /*ec*/)
 // default one
 void close_all(const std::vector<int> & whitelist, error_code & ec)
 {
-    std::unique_ptr<DIR, void(*)(DIR*)> dir{::opendir("/dev/fd"), +[](DIR* p){::closedir(p);}};
+    std::unique_ptr<DIR, void(*)(DIR*)> dir{::opendir("/proc/self/fd"), +[](DIR* p){::closedir(p);}};
+    if (dir.get() == nullptr)
+        dir.reset(::opendir("/dev/fd"));
     if (dir.get() == nullptr)
     {
-        ec = BOOST_PROCESS_V2_NAMESPACE::detail::get_last_error();
+        const long max_fd = ::sysconf(_SC_OPEN_MAX);
+        for (long fd = 0; fd < max_fd; fd++)
+            if (std::find(whitelist.begin(), whitelist.end(), static_cast<int>(fd)) == whitelist.end())
+                ::close(static_cast<int>(fd));
         return ;
     }
 
EOF
}
