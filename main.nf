#!/usr/bin/env nextflow
/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    annotation-cache/downloadvepcache
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    Github : https://github.com/annotation-cache/downloadvepcache
----------------------------------------------------------------------------------------
*/

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    IMPORT FUNCTIONS / MODULES / SUBWORKFLOWS / WORKFLOWS
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

include { ENSEMBLVEP_DOWNLOAD     } from './modules/nf-core/ensemblvep/download'
include { PIPELINE_INITIALISATION } from './subworkflows/local/utils_nfcore_downloadvepcache_pipeline'
include { PIPELINE_COMPLETION     } from './subworkflows/local/utils_nfcore_downloadvepcache_pipeline'
include { getGenomeAttribute      } from 'plugin/nf-core-utils'
include { softwareVersionsToYAML  } from 'plugin/nf-core-utils'

/*
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
    RUN MAIN WORKFLOW
~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
*/

params {

    // Params without a default here take it from nextflow.config, which reads them before this block runs

    // ---- output options ----

    // The output directory where the results will be saved. You have to use absolute paths to storage on Cloud infrastructure.
    outdir: String?

    // ---- Download options ----

    // Check that the expected cache file is listed in Ensembl's CHECKSUMS before downloading.
    preflight_check: Boolean = true

    // ---- Reference genome options ----

    // Name of genomes reference.
    genome: String?

    // VEP genome.
    vep_genome: String?

    // VEP species.
    vep_species: String?

    // VEP cache version.
    vep_cache_version: Integer?

    // ---- Annotation Cache config genome option ----

    // Git commit id for Annotation Cache config.
    custom_ac_config_version: String

    // Base directory for Annotation Cache config.
    custom_ac_config_base: String

    // ---- Institutional config options ----

    // Git commit id for Institutional configs.
    custom_config_version: String

    // Base directory for Institutional configs.
    custom_config_base: String

    // Institutional config name.
    config_profile_name: String?

    // Institutional config description.
    config_profile_description: String?

    // Institutional config contact information.
    config_profile_contact: String?

    // Institutional config URL link.
    config_profile_url: String?

    // ---- Generic options ----

    // Display version and exit.
    version: Boolean = false

    // Method used to save pipeline results to output directory.
    publish_dir_mode: String

    // Email address for completion summary.
    email: String?

    // Email address for completion summary, only when pipeline fails.
    email_on_fail: String?

    // Send plain-text email instead of HTML.
    plaintext_email: Boolean = false

    // Do not use coloured log outputs.
    monochrome_logs: Boolean

    // Boolean whether to validate parameters against the schema at runtime
    validate_params: Boolean = true

    // Suffix to add to the trace report filename. Default is the date and time in the format yyyy-MM-dd_HH-mm-ss.
    trace_report_suffix: String

    // Display the help message.
    // Untyped: --help also takes a param name, e.g. --help genome
    help = false

    // Display the full detailed help message.
    help_full: Boolean = false

    // Display hidden parameters in the help message (only works when --help or --help_full are provided).
    show_hidden: Boolean = false

    // ---- Set in config, not in the schema ----

    // Genome references, keyed by --genome, set in config
    genomes: Map = [:]
}

workflow {

    main:
    def vep_cache_version = params.vep_cache_version ?: getGenomeAttribute('vep_cache_version')
    def vep_genome        = params.vep_genome        ?: getGenomeAttribute('vep_genome')
    def vep_species       = params.vep_species       ?: getGenomeAttribute('vep_species')
    // SUBWORKFLOW: Run initialisation tasks
    PIPELINE_INITIALISATION(
        params.version,
        params.validate_params,
        args,
        params.outdir,
        params.genome,
        params.help,
        params.help_full,
        params.show_hidden,
    )

    ENSEMBLVEP_DOWNLOAD(
        channel.of(
            [
                [id: "${vep_cache_version}_${vep_genome}"],
                vep_genome,
                vep_species,
                vep_cache_version,
            ]
        ),
        params.preflight_check,
    )

    softwareVersionsToYAML(
        softwareVersions: channel.topic("versions"),
        nextflowVersion: workflow.nextflow.version,
    ).collectFile(
        storeDir: "${params.outdir}/pipeline_info",
        name: 'downloadvepcache_software_versions.yml',
        sort: true,
        newLine: true,
    )

    // SUBWORKFLOW: Run completion tasks
    PIPELINE_COMPLETION(
        params.email,
        params.email_on_fail,
        params.plaintext_email,
        params.outdir,
        params.monochrome_logs,
    )

    publish:
    cache = ENSEMBLVEP_DOWNLOAD.out.cache.map { meta, file -> [meta + [path: meta.id], file] }
}

output {
    cache {
        path { meta, path -> path >> meta.path }
    }
}
