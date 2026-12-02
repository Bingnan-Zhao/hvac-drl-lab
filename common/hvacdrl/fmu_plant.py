"""Thin wrapper around an FMI 2.0 co-simulation FMU (fmpy) for RL environments."""
import shutil

import numpy as np
from fmpy import extract, read_model_description
from fmpy.fmi2 import FMU2Slave


class FMUPlant:
    """Load an FMU once; ``reset`` re-initialises it at a given start time.

    ``step(inputs, duration, substep)`` applies constant inputs for ``duration``
    seconds and returns the outputs averaged over the communication sub-steps
    (trapezoidal rule, or ``average="end"``: mean of the values at the end of each
    sub-step, which ignores the output read just after the inputs were changed),
    plus the outputs at the end of the step.

    Optional settings (defaults keep the behaviour used by Cases 01-05):
    - ``new_instance_on_reset``: create a new FMU instance at every reset instead of calling fmi2Reset.
      with some FMUs, fmi2Reset does not restart the time events of sampled blocks; after a reset to an
      earlier start time a sampler (e.g. the G36 trim and respond block) can stay silent for the whole run,
      so results depend on what the instance simulated before.
    - ``comm_step``: upper limit (s) of the communication step; a requested sub-step is split into steps of
      this length (outputs still averaged over all of them). Short steps help the solver inside the FMU at
      events (Newton iterations at AHU start and stop).
    - ``tolerance``: relative tolerance passed to fmi2SetupExperiment (None: the FMU default).
    """

    def __init__(self, path, inputs, outputs, start_values=None, new_instance_on_reset=False,
                 comm_step=None, tolerance=None):
        self.md = read_model_description(path)
        self.dir = extract(path)
        self.vr = {v.name: v.valueReference for v in self.md.modelVariables}
        self.inputs, self.outputs = list(inputs), list(outputs)
        self.vr_in = [self.vr[n] for n in self.inputs]
        self.vr_out = [self.vr[n] for n in self.outputs]
        self.start_values = start_values or {}
        self.new_instance_on_reset = new_instance_on_reset
        self.comm_step = comm_step
        self.tolerance = tolerance
        self._instantiate()

    def _instantiate(self):
        self.fmu = FMU2Slave(guid=self.md.guid, unzipDirectory=self.dir,
                             modelIdentifier=self.md.coSimulation.modelIdentifier, instanceName="plant")
        self.fmu.instantiate()
        self._initialised = False

    def _free_instance(self):
        try:
            if self._initialised:
                self.fmu.terminate()
        except Exception:  # noqa: BLE001
            pass
        try:
            self.fmu.freeInstance()
        except Exception:  # noqa: BLE001
            pass

    def reset(self, t0, inputs):
        if self._initialised:
            if self.new_instance_on_reset:
                self._free_instance()
                self._instantiate()
            else:
                self.fmu.reset()
        if self.tolerance is None:
            self.fmu.setupExperiment(startTime=t0)
        else:
            self.fmu.setupExperiment(tolerance=self.tolerance, startTime=t0)
        self.fmu.enterInitializationMode()
        for n, v in self.start_values.items():
            self.fmu.setReal([self.vr[n]], [v])
        self.fmu.setReal(self.vr_in, list(inputs))
        self.fmu.exitInitializationMode()
        self._initialised = True
        self.t = float(t0)
        return dict(zip(self.outputs, self.fmu.getReal(self.vr_out)))

    def step(self, inputs, duration, substep=600.0, average="trapezoid"):
        self.fmu.setReal(self.vr_in, list(inputs))
        if self.comm_step is not None:
            substep = min(substep, self.comm_step)
        n = int(round(duration / substep))
        y0 = np.array(self.fmu.getReal(self.vr_out))
        acc = np.zeros_like(y0)
        for _ in range(n):
            self.fmu.doStep(currentCommunicationPoint=self.t, communicationStepSize=substep)
            self.t += substep
            y1 = np.array(self.fmu.getReal(self.vr_out))
            acc += 0.5 * (y0 + y1) if average == "trapezoid" else y1
            y0 = y1
        mean = dict(zip(self.outputs, acc / n))
        end = dict(zip(self.outputs, y0))
        return mean, end

    # FMU state (for one-step look-ahead, e.g. an hourly brute-force benchmark)
    def get_state(self):
        return self.fmu.getFMUState(), self.t

    def set_state(self, state):
        self.fmu.setFMUState(state[0])
        self.t = state[1]

    def free_state(self, state):
        self.fmu.freeFMUState(state[0])

    def close(self):
        self._free_instance()
        shutil.rmtree(self.dir, ignore_errors=True)
