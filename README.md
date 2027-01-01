# Kodi Docker Build

This is a small tool that utilises Docker to build Kodi and some of it's specific extesnions for [LG webOS](https://kodi.tv/download/webos/).

For whatever reason, the LG webOS version of Kodi does not ship with the vfs.rar extension and the binary is not provided online (that I could easily find). 

# Running docker build command

This docker file clones and builds whatever the current Kodi master version is

```bash
docker build --build-arg JOBS=4 --platform linux/amd64 --progress=plain --output type=local,dest=out . 2>&1 | tee build.log
```

Change JOBS= to whatever number of cores you have on your computer. Fastest to run on an x86_64 type machine.