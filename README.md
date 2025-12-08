# lugre

This repository contains analysis software for the
[LuGRE](https://etd.gsfc.nasa.gov/our-work/lunar-gnss-receiver-experiment-lugre/)
(Lunar GNSS Receiver Experiment) [Mission
Data](https://zenodo.org/records/16411687).

The repository uses [just](https://github.com/casey/just) to run tasks. You can
run `just` to print the available recipes.

## Quickstart

1. Run `just venv` to create a Python virtual environment containing the
required software. This requires [uv](https://docs.astral.sh/uv/).

2. Run `source .venv/bin/activate` to activate the virtual environment.

3. Run `just all` to fetch the LuGRE Mission Data and run all the analysis.
