"""Exercise the UART client and real C firmware through a functional MMIO model."""
import io
import subprocess
import tempfile
from pathlib import Path
from custom import load
from matrix_benchmark import run_case, suite

class Pipe:
    def __init__(self, proc):
        self.proc = proc
    def read(self, n):
        return self.proc.stdout.read(n)
    def write(self, data):
        self.proc.stdin.write(data)
        self.proc.stdin.flush()

if __name__ == '__main__':
    root = Path(__file__).resolve().parents[1]
    with tempfile.TemporaryDirectory() as temp:
        exe = Path(temp)/'model'
        subprocess.run(['cc','-std=c11','-Wall','-Wextra','-Werror','-DMATRIX_HOST_TEST',
                        '-Itests/host','-Iinclude','tests/host/model.c','src/matrix_accel.c',
                        'src/matrix_benchmark.c','examples/product.c','-o',exe], cwd=root, check=True)
        with subprocess.Popen([exe], stdin=subprocess.PIPE, stdout=subprocess.PIPE) as proc:
            try:
                port = Pipe(proc)
                print('Functional model only. Ignore synthetic cycle counts.')
                run_case(port,*load(root/'examples/input.json'))
                suite(port, 10, 13, io.StringIO())
                proc.stdin.close()
                assert proc.wait(timeout=5)==0
            finally:
                if proc.poll() is None:
                    proc.kill()
