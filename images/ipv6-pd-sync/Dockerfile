FROM scratch
COPY --chmod=0555 ipv6-pd-sync /ipv6-pd-sync
USER 65532:65532
ENTRYPOINT ["/ipv6-pd-sync"]
CMD ["controller"]
