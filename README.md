# Kodi Docker Build

Small tool to utilise Docker to build Kodi. 

I was having trouble building Kodi for the vfs.rar extension for my LG WebOS TV, but the binaries are not provided for the WebOS version of Kodi (for whatever reason). 

# Running docker build command

This pulls and builds whatever the current Kodi master version is

```bash
docker build --build-arg JOBS=4 --platform linux/amd64 --progress=plain --output type=local,dest=out . 2>&1 | tee build.log
```

Change JOBS= to whatever number of cores you have on your computer. Fastest to run on an x86_64 type machine.